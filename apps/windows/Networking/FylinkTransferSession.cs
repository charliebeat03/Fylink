using System;
using System.Collections.Generic;
using System.IO;
using System.Security.Cryptography;
using System.Text;
using System.Threading;
using System.Threading.Tasks;
using System.Web.Script.Serialization;
using Fylink.Windows.Security;

namespace Fylink.Windows.Networking {
  public sealed class FylinkTransferOutcome {
    public string Status { get; private set; }
    public long BytesTransferred { get; private set; }
    public string FilePath { get; private set; }
    public FylinkTransferOutcome(string status,long bytes,string path=null) { Status=status; BytesTransferred=bytes; FilePath=path; }
  }

  /// <summary>Bounded-memory file transfer over an already paired TLS stream.</summary>
  public sealed class FylinkTransferSession {
    private readonly Stream stream;
    private readonly PairingSessionGate gate;
    private readonly JavaScriptSerializer serializer = new JavaScriptSerializer { MaxJsonLength=FylinkFrameCodec.MaxControlBytes, RecursionLimit=32 };
    private readonly TimeSpan timeout;
    public FylinkTransferSession(Stream stream,PairingSessionGate gate,TimeSpan? timeout=null) {
      this.stream=stream ?? throw new ArgumentNullException(nameof(stream));
      this.gate=gate ?? throw new ArgumentNullException(nameof(gate));
      this.timeout=timeout ?? TimeSpan.FromSeconds(45);
    }

    public async Task<FylinkTransferOutcome> SendFileAsync(string path,Action<long,long> progress,CancellationToken token) {
      EnsurePaired();
      var info=new FileInfo(path);
      if(!info.Exists) throw new FileNotFoundException("File to send was not found.",path);
      string id=Guid.NewGuid().ToString("D").ToLowerInvariant();
      string hash=HashFile(path);
      string name=Path.GetFileName(path);
      await WriteControl(FylinkTransferProtocol.Offer(id,name,info.Length,hash),token).ConfigureAwait(false);
      var decision=await ReadControl("transfer_decision",token).ConfigureAwait(false);
      if(!FylinkTransferProtocol.ParseDecision(decision,id)) return new FylinkTransferOutcome("rejected",0);
      int chunkSize=FylinkTransferProtocol.ParseReady(await ReadControl("transfer_ready",token).ConfigureAwait(false),id);
      long sent=0; uint sequence=0; byte[] buffer=new byte[chunkSize];
      using(var input=new FileStream(path,FileMode.Open,FileAccess.Read,FileShare.Read,chunkSize,true)) {
        while(true) {
          int read=await input.ReadAsync(buffer,0,buffer.Length,token).ConfigureAwait(false);
          if(read==0) break;
          byte[] data=new byte[read]; Buffer.BlockCopy(buffer,0,data,0,read);
          byte[] frame=FylinkFrameCodec.EncodeBinary(UuidBytes(id),sequence++,checked((ulong)sent),data);
          await FylinkFrameCodec.WriteFrameAsync(stream,frame,token).ConfigureAwait(false);
          sent+=read; if(progress!=null) progress(sent,info.Length);
        }
      }
      await WriteControl(FylinkTransferProtocol.Finish(id,sent,hash),token).ConfigureAwait(false);
      string status=FylinkTransferProtocol.ParseResult(await ReadControl("transfer_result",token).ConfigureAwait(false),id);
      return new FylinkTransferOutcome(status,sent);
    }

    public async Task<FylinkTransferOutcome> ReceiveFileAsync(string directory,Func<TransferOffer,Task<bool>> approve,Action<long,long> progress,CancellationToken token,Func<TransferOffer,Task<string>> chooseDestination=null) {
      EnsurePaired();
      if(approve==null) throw new ArgumentNullException(nameof(approve));
      var offer=FylinkTransferProtocol.ParseOffer(await ReadControl("transfer_offer",token).ConfigureAwait(false));
      if(!await approve(offer).ConfigureAwait(false)) {
        await WriteControl(FylinkTransferProtocol.Decision(offer.TransferId,false,"user_rejected"),token).ConfigureAwait(false);
        return new FylinkTransferOutcome("rejected",0);
      }
      string outputDirectory=chooseDestination==null ? directory : await chooseDestination(offer).ConfigureAwait(false);
      if(String.IsNullOrWhiteSpace(outputDirectory)) {
        await WriteControl(FylinkTransferProtocol.Decision(offer.TransferId,false,"destination_cancelled"),token).ConfigureAwait(false);
        return new FylinkTransferOutcome("rejected",0);
      }
      Directory.CreateDirectory(outputDirectory);
      string target=UniquePath(outputDirectory,offer.FileName);
      string temp=Path.Combine(outputDirectory,".fylink-"+Guid.NewGuid().ToString("N")+".part");
      long received=0; uint expectedSequence=0; TransferFinish finishRecord=null;
      try {
        using(var output=new FileStream(temp,FileMode.CreateNew,FileAccess.Write,FileShare.None,64*1024,true)) {
          await WriteControl(FylinkTransferProtocol.Decision(offer.TransferId,true),token).ConfigureAwait(false);
          await WriteControl(FylinkTransferProtocol.Ready(offer.TransferId),token).ConfigureAwait(false);
          while(true) {
            byte[] body=await ReadFrameBody(token).ConfigureAwait(false);
            if(body.Length==0) throw new InvalidDataException("Empty transfer frame.");
            if(body[0]==FylinkFrameCodec.BinaryKind) {
              if(body.Length<30 || body.Length>FylinkTransferProtocol.MaxChunkBytes+29) throw new InvalidDataException("Invalid binary chunk length.");
              byte[] id=new byte[16]; Buffer.BlockCopy(body,1,id,0,16);
              uint sequence=ReadUInt32(body,17); ulong offset=ReadUInt64(body,21);
              int dataLength=body.Length-29;
              if(!BytesEqual(id,UuidBytes(offer.TransferId)) || sequence!=expectedSequence || offset!=(ulong)received || dataLength>FylinkTransferProtocol.MaxChunkBytes || received+dataLength>offer.Size)
                throw new InvalidDataException("Binary chunk is out of order or exceeds offered size.");
              await output.WriteAsync(body,29,dataLength,token).ConfigureAwait(false);
              received+=dataLength; expectedSequence++;
              if(progress!=null) progress(received,offer.Size);
              continue;
            }
            if(body[0]!=FylinkFrameCodec.JsonKind) throw new InvalidDataException("Unexpected frame during transfer.");
            var message=DecodeJsonBody(body);
            if(!Object.Equals(message["type"],"transfer_finish")) throw new InvalidDataException("Expected transfer_finish.");
            finishRecord=FylinkTransferProtocol.ParseFinish(message,offer.TransferId);
            await output.FlushAsync(token).ConfigureAwait(false);
            break;
          }
        }
        string actualHash=HashFile(temp);
        // Re-read the final finish envelope to validate it outside the output scope.
        // The parsed values are held in the transfer state below.
        // (The local values are captured before leaving the loop.)
        return await VerifyAndPublish(temp,target,offer,received,actualHash,finishRecord,token).ConfigureAwait(false);
      } catch {
        try { if(File.Exists(temp)) File.Delete(temp); } catch { }
        throw;
      }
    }

    private async Task<FylinkTransferOutcome> VerifyAndPublish(string temp,string target,TransferOffer offer,long received,string actualHash,TransferFinish finish,CancellationToken token) {
      // Finish is checked by the receive loop before this method is called.
      if(finish==null || finish.BytesTransferred!=received || !String.Equals(finish.Sha256,offer.Sha256,StringComparison.OrdinalIgnoreCase) || received!=offer.Size || !String.Equals(actualHash,offer.Sha256,StringComparison.OrdinalIgnoreCase)) {
        if(File.Exists(temp)) File.Delete(temp);
        await WriteControl(FylinkTransferProtocol.Result(offer.TransferId,"hash_mismatch",actualHash),token).ConfigureAwait(false);
        return new FylinkTransferOutcome("hash_mismatch",received);
      }
      File.Move(temp,target);
      await WriteControl(FylinkTransferProtocol.Result(offer.TransferId,"completed",actualHash),token).ConfigureAwait(false);
      return new FylinkTransferOutcome("completed",received,target);
    }

    private async Task<IDictionary<string,object>> ReadControl(string expected,CancellationToken token) {
      using(var cts=CancellationTokenSource.CreateLinkedTokenSource(token)) {
        cts.CancelAfter(timeout);
        byte[] body=await ReadFrameBody(cts.Token).ConfigureAwait(false);
        if(body.Length<2 || body[0]!=FylinkFrameCodec.JsonKind) throw new InvalidDataException("Expected control frame.");
        var message=DecodeJsonBody(body);
        if(!Object.Equals(message["type"],expected)) throw new InvalidDataException("Expected "+expected+".");
        return message;
      }
    }

    private async Task<byte[]> ReadFrameBody(CancellationToken token) {
      using(var cts=CancellationTokenSource.CreateLinkedTokenSource(token)) {
        cts.CancelAfter(timeout);
        return await FylinkFrameCodec.ReadFrameAsync(stream,cts.Token).ConfigureAwait(false);
      }
    }

    private IDictionary<string,object> DecodeJsonBody(byte[] body) {
      byte[] frame=new byte[body.Length+4]; uint len=(uint)body.Length;
      frame[0]=(byte)(len>>24); frame[1]=(byte)(len>>16); frame[2]=(byte)(len>>8); frame[3]=(byte)len;
      Buffer.BlockCopy(body,0,frame,4,body.Length);
      return FylinkFrameCodec.DecodeJsonFrame(frame);
    }

    private Task WriteControl(IDictionary<string,object> message,CancellationToken token) =>
      FylinkFrameCodec.WriteFrameAsync(stream,FylinkFrameCodec.EncodeJson(serializer.Serialize(message)),token);

    private void EnsurePaired() {
      if(!gate.AllowsBinary() || !gate.AllowsControl("transfer_offer")) throw new InvalidOperationException("Transfer is blocked until pairing completes.");
    }

    private static string HashFile(string path) {
      using(var sha=SHA256.Create()) using(var input=new FileStream(path,FileMode.Open,FileAccess.Read,FileShare.Read,64*1024,FileOptions.SequentialScan))
        return BitConverter.ToString(sha.ComputeHash(input)).Replace("-","").ToLowerInvariant();
    }

    private static string UniquePath(string directory,string name) {
      string path=Path.Combine(directory,name); if(!File.Exists(path)) return path;
      string stem=Path.GetFileNameWithoutExtension(name),ext=Path.GetExtension(name);
      for(int i=1;i<10000;i++) { path=Path.Combine(directory,stem+" ("+i+")"+ext); if(!File.Exists(path)) return path; }
      throw new IOException("No free destination name is available.");
    }

    private static byte[] UuidBytes(string id) {
      string hex=id.Replace("-",""); byte[] bytes=new byte[16];
      for(int i=0;i<16;i++) bytes[i]=Convert.ToByte(hex.Substring(i*2,2),16);
      return bytes;
    }
    private static bool BytesEqual(byte[] a,byte[] b) {
      if(a.Length!=b.Length) return false; int diff=0; for(int i=0;i<a.Length;i++) diff|=a[i]^b[i]; return diff==0;
    }
    private static uint ReadUInt32(byte[] b,int o) { return ((uint)b[o]<<24)|((uint)b[o+1]<<16)|((uint)b[o+2]<<8)|b[o+3]; }
    private static ulong ReadUInt64(byte[] b,int o) { ulong value=0; for(int i=0;i<8;i++) value=(value<<8)|b[o+i]; return value; }
  }
}

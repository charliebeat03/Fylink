using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Text.RegularExpressions;

namespace Fylink.Windows.Networking {
  public sealed class TransferOffer {
    public string TransferId { get; private set; }
    public string FileName { get; private set; }
    public long Size { get; private set; }
    public string Sha256 { get; private set; }
    public string MimeType { get; private set; }
    public TransferOffer(string id,string name,long size,string hash,string mime) { TransferId=id; FileName=name; Size=size; Sha256=hash; MimeType=mime; }
  }
  public sealed class TransferFinish {
    public long BytesTransferred { get; private set; }
    public string Sha256 { get; private set; }
    public TransferFinish(long bytes,string hash) { BytesTransferred=bytes; Sha256=hash; }
  }
  public static class FylinkTransferProtocol {
    public const int MaxChunkBytes=256*1024, MaxFileNameBytes=255;
    private static readonly Regex Uuid=new Regex(@"^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[1-5][0-9a-fA-F]{3}-[89abAB][0-9a-fA-F]{3}-[0-9a-fA-F]{12}$",RegexOptions.Compiled);
    private static readonly Regex Hash=new Regex(@"^[0-9a-fA-F]{64}$",RegexOptions.Compiled);
    public static IDictionary<string,object> Offer(string id,string name,long size,string hash,string mime="application/octet-stream") {
      ValidateId(id); ValidateName(name);
      if(size<0 || !Hash.IsMatch(hash??"") || String.IsNullOrEmpty(mime) || Encoding.UTF8.GetByteCount(mime)>127) throw new ArgumentException("Invalid transfer offer metadata.");
      return Envelope("transfer_offer",new Dictionary<string,object>{{"transferId",id},{"fileName",name},{"size",size},{"sha256",hash.ToLowerInvariant()},{"mimeType",mime},{"kind","file"}});
    }
    public static TransferOffer ParseOffer(IDictionary<string,object> message) {
      var b=Body(message,"transfer_offer"); string id=GetString(b,"transferId"),name=GetString(b,"fileName"),hash=GetString(b,"sha256"),mime=GetString(b,"mimeType"); long size=GetLong(b,"size");
      ValidateId(id); ValidateName(name);
      if(size<0 || !Hash.IsMatch(hash) || String.IsNullOrEmpty(mime) || Encoding.UTF8.GetByteCount(mime)>127 || !Object.Equals(b.ContainsKey("kind")?b["kind"]:null,"file")) throw new FormatException("Invalid transfer offer metadata.");
      return new TransferOffer(id,name,size,hash.ToLowerInvariant(),mime);
    }
    public static IDictionary<string,object> Decision(string id,bool accepted,string reason=null) {
      ValidateId(id); if(reason!=null && Encoding.UTF8.GetByteCount(reason)>256) throw new ArgumentException("Reason too long.");
      var b=new Dictionary<string,object>{{"transferId",id},{"accepted",accepted}}; if(reason!=null)b["reason"]=reason;
      return Envelope("transfer_decision",b);
    }
    public static bool ParseDecision(IDictionary<string,object> message,string expectedId) {
      var b=Body(message,"transfer_decision");
      if(!Object.Equals(GetString(b,"transferId"),expectedId) || !b.ContainsKey("accepted") || !(b["accepted"] is bool)) throw new FormatException("Invalid transfer decision.");
      if(b.ContainsKey("reason") && b["reason"]!=null && (!(b["reason"] is string) || Encoding.UTF8.GetByteCount((string)b["reason"])>256)) throw new FormatException("Invalid transfer rejection reason.");
      return (bool)b["accepted"];
    }
    public static IDictionary<string,object> Ready(string id,int chunkSize=MaxChunkBytes) {
      ValidateId(id); if(chunkSize<1 || chunkSize>MaxChunkBytes) throw new ArgumentOutOfRangeException(nameof(chunkSize));
      return Envelope("transfer_ready",new Dictionary<string,object>{{"transferId",id},{"chunkSize",chunkSize}});
    }
    public static int ParseReady(IDictionary<string,object> message,string expectedId) {
      var b=Body(message,"transfer_ready"); long size=GetLong(b,"chunkSize");
      if(!Object.Equals(GetString(b,"transferId"),expectedId) || size<1 || size>MaxChunkBytes) throw new FormatException("Invalid transfer_ready.");
      return (int)size;
    }
    public static IDictionary<string,object> Finish(string id,long bytes,string hash) {
      ValidateId(id); if(bytes<0 || !Hash.IsMatch(hash??"")) throw new ArgumentException("Invalid transfer finish.");
      return Envelope("transfer_finish",new Dictionary<string,object>{{"transferId",id},{"bytesTransferred",bytes},{"sha256",hash.ToLowerInvariant()}});
    }
    public static TransferFinish ParseFinish(IDictionary<string,object> message,string expectedId) {
      var b=Body(message,"transfer_finish"); long bytes=GetLong(b,"bytesTransferred"); string hash=GetString(b,"sha256");
      if(!Object.Equals(GetString(b,"transferId"),expectedId) || bytes<0 || !Hash.IsMatch(hash)) throw new FormatException("Invalid transfer_finish.");
      return new TransferFinish(bytes,hash.ToLowerInvariant());
    }
    public static IDictionary<string,object> Result(string id,string status,string hash=null) {
      ValidateId(id); if(!new[]{"completed","hash_mismatch","rejected","failed","cancelled"}.Contains(status) || (hash!=null && !Hash.IsMatch(hash))) throw new ArgumentException("Invalid transfer result.");
      var b=new Dictionary<string,object>{{"transferId",id},{"status",status}}; if(hash!=null)b["sha256"]=hash.ToLowerInvariant();
      return Envelope("transfer_result",b);
    }
    public static string ParseResult(IDictionary<string,object> message,string expectedId) {
      var b=Body(message,"transfer_result"); string status=GetString(b,"status");
      if(!Object.Equals(GetString(b,"transferId"),expectedId) || !new[]{"completed","hash_mismatch","rejected","failed","cancelled"}.Contains(status)) throw new FormatException("Invalid transfer_result.");
      if(b.ContainsKey("sha256") && b["sha256"]!=null && (!(b["sha256"] is string) || !Hash.IsMatch((string)b["sha256"]))) throw new FormatException("Invalid transfer result hash.");
      return status;
    }
    public static IDictionary<string,object> Cancel(string id,string reason="user_cancelled") {
      ValidateId(id); if(String.IsNullOrEmpty(reason) || Encoding.UTF8.GetByteCount(reason)>64) throw new ArgumentException("Invalid cancellation reason.");
      return Envelope("transfer_cancel",new Dictionary<string,object>{{"transferId",id},{"reason",reason}});
    }
    private static IDictionary<string,object> Body(IDictionary<string,object> m,string type) {
      if(m==null || !m.ContainsKey("v") || Convert.ToInt32(m["v"])!=1 || !Object.Equals(m.ContainsKey("type")?m["type"]:null,type) || !(m.ContainsKey("id") && m["id"] is string && Uuid.IsMatch((string)m["id"])) || !(m.ContainsKey("body") && m["body"] is IDictionary<string,object>)) throw new FormatException("Invalid "+type+" envelope.");
      return (IDictionary<string,object>)m["body"];
    }
    private static IDictionary<string,object> Envelope(string type,IDictionary<string,object> body) => new Dictionary<string,object>{{"v",1},{"type",type},{"id",Guid.NewGuid().ToString("D").ToLowerInvariant()},{"body",body}};
    private static string GetString(IDictionary<string,object> b,string key) { if(!b.ContainsKey(key) || !(b[key] is string)) throw new FormatException("Missing "+key+"."); return (string)b[key]; }
    private static long GetLong(IDictionary<string,object> b,string key) { if(!b.ContainsKey(key) || !(b[key] is long || b[key] is int)) throw new FormatException("Missing or invalid "+key+"."); return Convert.ToInt64(b[key]); }
    private static void ValidateId(string id) { if(!Uuid.IsMatch(id??"")) throw new ArgumentException("Invalid transfer ID."); }
    private static void ValidateName(string name) {
      if(String.IsNullOrEmpty(name) || name=="." || name==".." || name.EndsWith(".",StringComparison.Ordinal) || name.EndsWith(" ",StringComparison.Ordinal) || Encoding.UTF8.GetByteCount(name)>MaxFileNameBytes)
        throw new ArgumentException("Unsafe or oversized file name.");
      if(name.Any(c => c < 32 || "<>:\"/\\|?*".IndexOf(c)>=0))
        throw new ArgumentException("File name contains a character unsupported by Windows.");
      string stem=name.Split('.')[0];
      if(Regex.IsMatch(stem,@"^(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])$",RegexOptions.IgnoreCase))
        throw new ArgumentException("File name is reserved by Windows.");
    }
  }
}

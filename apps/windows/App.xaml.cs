using System;
using System.Windows;
using Fylink.Windows.Security;

namespace Fylink.Windows {
  public partial class App : Application {
    private DeviceIdentity _identity;
    public DeviceIdentity Identity { get { return _identity; } }

    protected override void OnStartup(StartupEventArgs e) {
      try {
        _identity = DeviceIdentity.LoadOrCreate();
      } catch (Exception ex) {
        MessageBox.Show(
          "Fylink no pudo inicializar la identidad local segura. No se iniciarán conexiones.\n\n" + ex.Message,
          "Fylink",
          MessageBoxButton.OK,
          MessageBoxImage.Error);
        Shutdown(-1);
        return;
      }
      base.OnStartup(e);
    }

    protected override void OnExit(ExitEventArgs e) {
      if (_identity != null) _identity.Dispose();
      base.OnExit(e);
    }
  }
}

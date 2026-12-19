# macOS settings, carried over from the old Mac. Only values that differ from
# a fresh macOS install are listed. They're applied (as the primary user) on
# every rebuild, but not locked: changing one in System Settings works until
# the next rebuild puts it back.
{ ... }:
{
  system.defaults = {
    dock = {
      autohide = true;
      orientation = "right";
      tilesize = 128;
      show-recents = false;
      # Don't rearrange Spaces based on most recent use.
      mru-spaces = false;
      # No pinned apps (the old Mac's Dock had none).
      persistent-apps = [ ];
      # Hot corners: top-right starts the screen saver; bottom-right does
      # nothing (macOS defaults it to Quick Note).
      wvous-tr-corner = 5;
      wvous-br-corner = 1;
    };

    finder = {
      FXPreferredViewStyle = "clmv"; # column view
      ShowStatusBar = true;
      ShowExternalHardDrivesOnDesktop = true;
    };

    NSGlobalDomain = {
      AppleInterfaceStyle = "Dark";
      "com.apple.trackpad.scaling" = 2.0; # tracking speed
    };

    universalaccess = {
      reduceMotion = true;
      # Zoom by holding Control and scrolling.
      closeViewScrollWheelToggle = true;
    };

    # Per-app settings.
    CustomUserPreferences = {
      # Holding a key in Emacs repeats it instead of showing the accent picker.
      "org.gnu.Emacs".ApplePressAndHoldEnabled = false;
    };
  };

  # Caps Lock acts as Control, on every keyboard (built-in and external).
  # Applied with `hidutil` on rebuild and again at every boot.
  system.keyboard = {
    enableKeyMapping = true;
    remapCapsLockToControl = true;
  };

  # Touch ID for sudo, via /etc/pam.d/sudo_local (survives macOS updates).
  security.pam.services.sudo_local.touchIdAuth = true;
}

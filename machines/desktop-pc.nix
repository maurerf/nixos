# desktop-pc: Workstation with a Niri desktop and Steam, dual-booted beside
# Windows. Decisions: https://github.com/maurerf/nixos/issues/21
{ pkgs, ... }:

{
  imports = [
    ../modules/nixos-base.nix
  ];

  networking.hostName = "desktop-pc";
  nixpkgs.config.allowUnfree = true;
  system.stateVersion = "26.05";

  # systemd-boot on the Windows ESP (/efi), kernels on XBOOTLDR (/boot).
  # Windows Boot Manager is detected on the shared ESP. The menu defaults to
  # the newest generation (NixOS rewrites loader.conf on every switch).
  boot.loader.systemd-boot = {
    enable = true;
    xbootldrMountPoint = "/boot";
    configurationLimit = 10;
    editor = false;
  };
  boot.loader.efi = {
    efiSysMountPoint = "/efi";
    canTouchEfiVariables = true;
  };
  boot.loader.timeout = 5;
  zramSwap.enable = true;

  # SSH from the Mac is the rescue route, so its public key is declared here
  # and works from the first boot. Keyboard-interactive is off too, or PAM
  # would still accept the password.
  users.users.fdm.openssh.authorizedKeys.keys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDeyUTBQK0BYz/cdQR8n6mzpGCrKPBTl+hcbqifCq8aK"
  ];
  services.openssh.settings = {
    PasswordAuthentication = false;
    KbdInteractiveAuthentication = false;
  };
  users.users.fdm.extraGroups = [ "networkmanager" "gamemode" "input" "uinput" ];

  # Mac-style Super+C/V: the xremap user service (Home Manager profile) reads
  # keyboards and writes a virtual one, so fdm needs input and uinput. The
  # access trade-off is recorded in docs/decisions.md.
  hardware.uinput.enable = true;

  # NVIDIA closed kernel module on the default driver branch, on trial: with the
  # open one, 10 of 24 suspends after about an hour awake hung on the way into
  # S3. Not proven to be the cause; evidence and end of the trial:
  # https://github.com/maurerf/nixos/issues/117
  services.xserver.videoDrivers = [ "nvidia" ];
  hardware.nvidia.open = false;
  # Keep VRAM across suspend: without it the GPU came back from S3 with lost
  # memory (Xid 13, failed modeset) and the next suspend hung. The closed module
  # does this through the nvidia-suspend and nvidia-resume services; the open one (595+)
  # uses kernel suspend notifiers.
  # Suspend only, no hibernation: https://github.com/maurerf/nixos/issues/69
  hardware.nvidia.powerManagement.enable = true;
  # The sleep key (F6 on the Magic Keyboard) suspended through logind on key
  # press; one such suspend came back after 6 s and the next hung
  # (2026-11-14). The key is left unbound; Super+Alt+Escape suspends. logind
  # reads this on reload or reboot, not on a switch.
  services.logind.settings.Login.HandleSuspendKey = "ignore";
  # The Logitech Bolt receiver woke the PC from S3 at once; wake by keyboard.
  services.udev.extraRules = ''
    ACTION=="add", SUBSYSTEM=="usb", ATTR{idVendor}=="046d", ATTR{idProduct}=="c548", ATTR{power/wakeup}="disabled"
  '';
  # Niri wiki: stop the driver keeping a large free buffer pool for niri.
  environment.etc."nvidia/nvidia-application-profiles-rc.d/50-limit-free-buffer-pool-in-wayland-compositors.json".text =
    builtins.toJSON {
      rules = [
        {
          pattern = { feature = "procname"; matches = "niri"; };
          profile = "Limit Free Buffer Pool On Wayland Compositors";
        }
      ];
      profiles = [
        {
          name = "Limit Free Buffer Pool On Wayland Compositors";
          settings = [ { key = "GLVidHeapReuseRatio"; value = 0; } ];
        }
      ];
    };

  # Session: Niri started by greetd + tuigreet. The module also brings the
  # swaylock PAM entry, polkit, portals and gnome-keyring; Nautilus is listed
  # below.
  programs.niri.enable = true;
  services.greetd = {
    enable = true;
    useTextGreeter = true;
    settings.default_session.command =
      "${pkgs.tuigreet}/bin/tuigreet --time --remember --asterisks --cmd niri-session";
  };

  # Blank the text console, and so tuigreet, after 15 min without input, like
  # swayidle in the Niri session. On the nvidia-drm console a blank turns the
  # display off, so the monitor goes to standby; a key press wakes it.
  # Takes effect after a reboot.
  boot.kernelParams = [ "consoleblank=900" ];
  environment.sessionVariables.NIXOS_OZONE_WL = "1";

  # Audio and Bluetooth: module defaults, no WirePlumber overrides.
  hardware.bluetooth.enable = true;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  # Gaming: plain Proton through Xwayland by default; gamescope per game only.
  programs.steam = {
    enable = true;
    extraCompatPackages = [ pkgs.proton-ge-bin ];
  };
  programs.gamescope.enable = true;
  programs.gamemode.enable = true;

  # Claude Code (glibc) runs through nix-ld; both coding tools sandbox with
  # bubblewrap, Claude Code also needs socat.
  programs.nix-ld.enable = true;

  environment.systemPackages = with pkgs; [
    xwayland-satellite # Niri spawns it on demand for X11 apps (Steam)
    polkit_gnome # agent, started from niri.kdl
    nautilus
    libnotify # notify-send
    bubblewrap
    socat
    mangohud
  ];
}

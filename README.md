# nix-darwin configuration

Declarative setup for my Macs: [nix-darwin](https://github.com/nix-darwin/nix-darwin) via flakes, on [Determinate Nix](https://docs.determinate.systems), with Homebrew installed and pinned by [nix-homebrew](https://github.com/zhaofengli/nix-homebrew).

- **CLI tools** come from nixpkgs. **GUI apps** come from nixpkgs where that works well, otherwise Homebrew casks, and a few from the Mac App Store.
- **Everything is pinned** in `flake.lock`, including the Homebrew taps.
- **No pile-up:** casks and formulae not declared here are uninstalled on rebuild. Don't run `brew install`; add the app here instead.
- **Dotfiles** live in a separate chezmoi repo. Nix installs tools; chezmoi owns their config files. Nothing here writes to `~`.
- **Secrets** never go in this repo. 1Password is the source (SSH agent, `op` CLI).
- **Swift toolchains and Xcode** are never provided by Nix: Xcode is installed by hand, and Swift comes from mise, per project.

## Layout

```
flake.nix                    inputs; one darwinConfigurations entry per Mac
flake.lock                   pinned versions of everything
hosts/<hostname>.nix         per-Mac settings (platform, user, name, extras)
modules/darwin/
  default.nix                imports everything below (shared by all Macs)
  common.nix                 Determinate integration, zsh, unfree packages
  packages.nix               CLI tools, direnv + nix-direnv, 1Password CLI
  apps.nix                   nixpkgs GUI apps, Homebrew casks, App Store apps
  macos-defaults.nix         Dock, Finder, trackpad, appearance, Touch ID for sudo
  fonts.nix                  fonts
modules/ci/                  Buildkite agent and CI VMs (see CI-README.md)
pkgs/                        small local packages not in nixpkgs
scripts/                     builds the CI VM image
```

CI Macs and VMs are set up separately: see [CI-README.md](CI-README.md).

Every other Mac gets all of `modules/darwin` plus its own `hosts/<hostname>.nix`. Lists (packages, casks) from both are combined; a host file can add to them. For a single value that should differ on one Mac, mark the shared one `lib.mkDefault` or override it in the host file with `lib.mkForce`.

---

## First run on a new Mac

### 1. Create your account
In Setup Assistant, set the **Account name** (short name) to match `system.primaryUser` in `hosts/<hostname>.nix` (`pado` for `m5-pro`). Setup Assistant suggests one based on your full name, so check it. The flake never creates or modifies accounts; it only refers to this one.

### 2. Sign in to iCloud and the App Store
App Store sign-in is required before the first build: the App Store apps in `apps.nix` are installed during it.

### 3. Install the Xcode Command Line Tools
They provide `git`, and Homebrew needs them.
```sh
xcode-select --install
```

### 4. Install Determinate Nix
Download and run the graphical installer: <https://install.determinate.systems/determinate-pkg/stable/Universal>.
Then open a **new** terminal window and check that it worked:
```sh
nix --version
```

### 5. Clone this repo
Use HTTPS: SSH keys aren't available until 1Password is set up.
```sh
git clone https://github.com/Arclite/nix.git ~/.config/nix-darwin
cd ~/.config/nix-darwin
```
For a Mac that isn't in `flake.nix` yet, see [Adding another Mac](#adding-another-mac) first.

### 6. First build (bootstrap)
First, give the terminal app you're using (e.g. Terminal) these permissions in System Settings → Privacy & Security. Without them, parts of the build fail with "Operation not permitted":
- **App Management:** lets the build update apps that are already installed (e.g. an App Store app that's out of date).
- **Full Disk Access:** lets it write protected settings, such as the accessibility ones.

`darwin-rebuild` isn't installed yet, so run it straight from nix-darwin, naming the host explicitly:
```sh
sudo -H nix run nix-darwin/master#darwin-rebuild -- switch --flake ~/.config/nix-darwin#m5-pro
```
(`-H` gives root its own home folder. Without it, Nix warns that `$HOME` "is not owned by you"; that warning is harmless.)

This takes a while. It installs Homebrew, every cask and App Store app, the CLI tools, fonts and macOS settings, and **sets the computer's hostname** to `m5-pro`.

- If it stops with *"Unexpected files in /etc"*, rename the files it lists and run the command again:
  - `/etc/nix/nix.custom.conf` was created by the Determinate installer; the flake now manages it. Check it first with `cat /etc/nix/nix.custom.conf`. If it's empty or only comments, rename it:
    `sudo mv /etc/nix/nix.custom.conf /etc/nix/nix.custom.conf.before-nix-darwin`.
    If it has real settings, move them into `determinateNix.customSettings` in `modules/darwin/common.nix` first.
  - Others (e.g. `/etc/zshrc`, `/etc/bashrc`): `sudo mv /etc/zshrc /etc/zshrc.before-nix-darwin`.
- Some casks prompt for your password or for permission to install a system extension or helper (Loopback, Tailscale, Proxyman). Approve these in System Settings → Privacy & Security.
- If the build fails partway (e.g. one app won't install), whatever came before the failure is already applied. Fix the cause and run the same command again; it only does what's left.

Open a new terminal afterwards. From now on, rebuild with the regular command (see [Day to day](#day-to-day)).

Log out and back in once, so all Dock, Finder and trackpad settings take effect.

### 7. Set up 1Password
1. Open 1Password and sign in.
2. Settings → Developer:
   - turn on **Use the SSH agent**
   - turn on **Integrate with 1Password CLI**
3. Check the CLI: `op whoami`.
4. Optional: enable the Safari extension.

### 8. Apply dotfiles with chezmoi
chezmoi provides `~/.ssh/config`, which points SSH at the 1Password agent. Until it exists, give this one command the agent socket directly:
```sh
SSH_AUTH_SOCK=~/Library/Group\ Containers/2BUA8C4S2C.com.1password/t/agent.sock \
  chezmoi init --apply git@github.com:Arclite/chezmoi.git
```
Open a new terminal. Then:
- Switch this repo's remote to SSH:
  `git -C ~/.config/nix-darwin remote set-url origin git@github.com:Arclite/nix.git`
- Sign in to the GitHub CLI: `gh auth login`.
- oh-my-zsh isn't managed by Nix or chezmoi. If you want it:
  `git clone https://github.com/ohmyzsh/ohmyzsh.git ~/.oh-my-zsh`

### 9. Xcode and toolchains
1. Download Xcode from <https://developer.apple.com/download/> and move it to `/Applications`.
2. Select it, accept the licence and install its components:
   ```sh
   sudo xcode-select -s /Applications/Xcode.app
   sudo xcodebuild -license accept
   xcodebuild -runFirstLaunch
   ```
3. Toolchains: mise installs what each project pins, including Swift. Run `mise install` in each project. Global defaults come from `~/.config/mise/config.toml` (chezmoi).

### 10. Manual checklist

**Not installed by this repo**
- [ ] Astro (ASO tool): download from its website
- [ ] Xcode (step 9)

**Licences / registration**
- [ ] Acorn
- [ ] AirBuddy
- [ ] DaisyDisk (direct licence)
- [ ] Dash
- [ ] Loopback
- [ ] Proxyman
- [ ] Rocket
- [ ] Sketch

**Sign-ins**
- [ ] 1Password (step 7)
- [ ] Tailscale
- [ ] Dia
- [ ] Discord
- [ ] Slack
- [ ] Copilot Money
- [ ] Craft
- [ ] Claude
- [ ] Fantastical (Flexibits account)
- [ ] Raycast
- [ ] Zed (optional)
- [ ] Developer and TestFlight (Apple ID)

**App setup**
- [ ] Raycast: import the `.rayconfig` exported from the old Mac, and set its hotkey to ⌘Space. To free ⌘Space, turn off Spotlight's shortcut in System Settings → Keyboard → Keyboard Shortcuts → Spotlight.
- [ ] Loopback: recreate virtual devices.
- [ ] Proxyman: install the helper tool and trust its root certificate.
- [ ] Dash: download docsets (or use Dash's sync).

**Permissions** (System Settings → Privacy & Security)
- [ ] Accessibility: Raycast, Rocket, AirBuddy
- [ ] Full Disk Access: DaisyDisk

**Fonts not in this repo**
- [ ] Install commercial or personally downloaded fonts by hand.

---

## Day to day

All commands are run from `~/.config/nix-darwin`.

### Apply changes
```sh
sudo -H darwin-rebuild switch --flake .
```
With no `#name`, the flake entry matching this Mac's hostname is used. Commit your changes; `flake.lock` too.

### Add or remove an app
1. Find it.
   - nixpkgs: `nix search nixpkgs <name>`, or <https://search.nixos.org/packages>. Check it supports `aarch64-darwin`.
   - Homebrew cask: `brew search --cask <name>`.
2. Add it to (or remove it from) the right list:
   - CLI tools: `packages.nix`
   - GUI apps: `apps.nix` (`environment.systemPackages`, `homebrew.casks`, or `homebrew.masApps`)
   - fonts: `fonts.nix`
   - one Mac only: `hosts/<hostname>.nix`
3. Rebuild.

Notes:
- Removing a cask uninstalls the app on the next rebuild. Its data is left in place (`cleanup = "uninstall"`).
- Removing an App Store app from `masApps` does **not** uninstall it. Delete it by hand.
- Prefer a cask over `masApps` when one exists.
- nixpkgs GUI apps are copied into `/Applications/Nix Apps`.

### Update everything
```sh
nix flake update              # nixpkgs, nix-darwin, Homebrew taps, …
sudo -H darwin-rebuild switch --flake .
git commit -am "Update flake.lock"
```
To update only one input: `nix flake update nixpkgs` (or `homebrew-cask`, etc.).
Casks that update themselves (most of them) keep doing so between flake updates; the others upgrade to the newly pinned version on rebuild.
Before a big update: `darwin-rebuild changelog` lists breaking changes in nix-darwin.

### Roll back
```sh
darwin-rebuild --list-generations
sudo -H darwin-rebuild --rollback            # previous generation
sudo -H darwin-rebuild --switch-generation 42 # a specific one
```
Or `git revert` the change and rebuild.
Rollback restores Nix-provided packages and settings exactly. Homebrew isn't versioned by Nix: casks removed by the bad change get reinstalled, but at the current version.

### Garbage collection
Determinate Nix does this automatically. There is deliberately no `nix.gc` setting here.

---

## Adding another Mac

1. Pick a hostname (letters, digits and dashes) and copy an existing host file:
   ```sh
   cp hosts/m5-pro.nix hosts/<new-hostname>.nix
   ```
2. Edit it:
   - `networking.computerName`
   - `system.primaryUser` and `users.users.<name>.home`, if the account name differs
   - leave `system.stateVersion = 7` for a fresh setup
3. Add a line to `darwinConfigurations` in `flake.nix`:
   ```nix
   <new-hostname> = mkHost "<new-hostname>";
   ```
4. Commit and push, then follow [First run](#first-run-on-a-new-mac) on the new Mac with `#<new-hostname>` in step 6.

Anything private or employer-specific belongs in a separate, private flake or repo, not here.

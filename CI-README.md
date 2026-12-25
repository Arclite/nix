# CI Macs and VMs

How to run [Black Highlighter](https://github.com/cocoatype/Highlighter)'s Buildkite jobs in macOS VMs on any Apple silicon Mac. The VMs keep their own files, simulators and build products, so they don't collide with other work on the Mac. They do share its CPU, memory and disk.

## Layout

```
modules/ci/
  default.nix             base for CI Macs and VMs (no personal apps or settings)
  agent.nix               the Buildkite agent and its tools (`ci.*` options)
  vm-host.nix             runs VMs with Tart (`services.ci-vms.*` options)
hosts/ci.nix              the CI Mac mini, which runs jobs directly
hosts/ci-vm.nix           the system inside every VM
scripts/build-ci-image.sh builds the VM image
```

There are three kinds of Mac here:

| | Configuration | Runs jobs |
|---|---|---|
| A personal Mac that also hosts VMs | `mkHost`, plus `services.ci-vms` | in VMs |
| A Mac that only hosts VMs | `mkCi`, plus `services.ci-vms` | in VMs |
| The CI mini | `mkCi "ci"` | directly |

## What you need

- An Apple silicon Mac running macOS 27.
- Memory: 12 GB for each VM by default, on top of what the Mac itself needs. An 8 GB Mac should run jobs directly instead.
- About 200 GB of free disk space. The base image is a 70 GB download.
- **At most two running macOS VMs per Mac.** Apple enforces this.

---

## Set up a Mac

### 1. Install Nix and clone this repo
Follow steps 3–5 of [First run on a new Mac](README.md#first-run-on-a-new-mac): Command Line Tools, Determinate Nix, and the clone.

### 2. Add the Mac's configuration
**A personal Mac:** add this to its `hosts/<hostname>.nix`:
```nix
services.ci-vms = {
  enable = true;
  vms = {
    ci-1 = { };
    ci-2 = { };
  };
};
```

**A Mac that only hosts VMs:** create `hosts/<name>.nix`, using the Mac's account name:
```nix
{ ... }:
{
  system.primaryUser = "builder";
  users.users.builder.home = "/Users/builder";
  system.stateVersion = 7;

  services.ci-vms = {
    enable = true;
    autoStart = true;
    vms = {
      ci-1 = { };
    };
  };

  power.sleep.computer = "never";
}
```
Then add `<name> = mkCi "<name>";` to `darwinConfigurations` in `flake.nix`.

Give VMs on different Macs different names, because the name is how each agent shows up in Buildkite. Each VM gets 6 cores and 12 GB unless you change it: `ci-1 = { cpu = 4; memory = 8192; };` (memory is in MB).

If the file is new, run `git add` on it. Nix ignores files git doesn't know about.

### 3. Apply it
The first time on a Mac:
```sh
sudo -H nix run nix-darwin/master#darwin-rebuild -- switch --flake ~/.config/nix-darwin#<name>
```
After that:
```sh
sudo -H darwin-rebuild switch --flake ~/.config/nix-darwin#<name>
```
If it stops with *"Unexpected files in /etc"*, see step 6 of the [main README](README.md#6-first-build-bootstrap).

Open a new terminal. `tart` and `ci-vms` should now be available. If you set `autoStart`, the VMs will keep trying and failing to start until the image exists. That's harmless.

### 4. Add the secrets
Two files, which **never go in this repo or in the image**. The Mac shares them with each VM, read-only, when it starts. Any job that runs in a VM can read them.

```sh
install -d -m 700 ~/.ci-vm-secrets
```

- **`token`**: a Buildkite agent token for the Default cluster. Create one for this Mac in Buildkite, under Agents → Default cluster → Agent Tokens, so you can revoke it separately. Copy it, then:
  ```sh
  (umask 077; pbpaste > ~/.ci-vm-secrets/token)
  ```
- **`highlighter-deploy`**: a private key that can read the Highlighter repo. Create one for this Mac:
  ```sh
  ssh-keygen -t ed25519 -N "" -C "$(hostname -s) CI" -f ~/.ci-vm-secrets/highlighter-deploy
  pbcopy < ~/.ci-vm-secrets/highlighter-deploy.pub
  ```
  Paste the public key into the Highlighter repo's Settings → Deploy keys. Leave write access off.

### 5. Build the image
```sh
~/.config/nix-darwin/scripts/build-ci-image.sh
```
The first run took 13 minutes on an M5 Pro with a fast connection, nearly all of it downloading. Later runs reuse the download and take a few minutes.

It starts from Cirrus Labs' Xcode image, adds the iOS runtime the tests need, applies `hosts/ci-vm.nix`, and restarts the VM to check that it all stuck. The result is a local Tart image called `cocoatype-ci`.

### 6. Start the VMs
```sh
ci-vms start
```
Within a minute or so, agents named `ci-1-1` and `ci-2-1` should appear in Buildkite's default queue and start taking jobs. If they don't, see [Troubleshooting](#troubleshooting).

---

## Day to day

| Command | What it does |
|---|---|
| `ci-vms start` | Starts the VMs, creating them from the image if needed |
| `ci-vms stop` | Shuts the VMs down. **Ends any job that's still running** |
| `ci-vms status` | Lists VMs and images |
| `ci-vms reset` | Stops and deletes the VMs, so the next start makes fresh ones |

With `autoStart`, VMs start at login and come back after `ci-vms stop`. To keep them stopped, turn `autoStart` off and rebuild.

VMs keep their build caches between jobs, which makes builds faster. Run `ci-vms reset` now and then, or if a VM starts misbehaving.

A Mac stays awake while its VMs run, but only on AC power. Closing a laptop's lid still puts it to sleep, which stalls its jobs.

### Change what's inside the VMs
Edit `hosts/ci-vm.nix` or `modules/ci/agent.nix`, then rebuild the image and replace the VMs:
```sh
scripts/build-ci-image.sh
ci-vms reset
ci-vms start
```
The image also needs rebuilding to pick up new package versions after `nix flake update`.

### Update Xcode or the iOS runtime
Change the defaults at the top of `scripts/build-ci-image.sh`, then rebuild the image as above. `ios_version` has to match the runtime in Highlighter's `scripts/test.ps1`. Available Xcode versions are the tags of [`macos-golden-gate-xcode`](https://github.com/cirruslabs/macos-image-templates/pkgs/container/macos-golden-gate-xcode).

Old downloads stay in Tart's cache. `tart list` shows them, and `tart delete <name>` removes one.

### Choose where a job runs
Every agent is in `default-queue` with `xcode=true`. To target one kind, add a tag to the step's `agents` in Buildkite:
- `deploy: "true"`: the CI mini, once it uses `hosts/ci.nix`
- `vm: "true"`: any VM

Without a tag, a job runs wherever there's room, **deploys included**. Signing certificates come from Buildkite secrets, so a deploy can run in a VM, though that hasn't been tested.

---

## How the VMs differ from the mini

These are set in `hosts/ci-vm.nix`:

- **Debug builds are signed ad hoc.** Catalyst tests normally need an Apple Development certificate, which the VMs don't have. Release builds keep their normal signing.
- **At most two Swift Testing tests run at once in each process.** VMs encode HEIC in software. When parallel tests use up every thread, the encoder can never finish and the run hangs.
- **Swift packages are fetched over HTTPS.** The deploy key only covers the Highlighter repo.

## Security

- Keep **Allow builds from third-party forked repositories** off in the Buildkite pipeline's GitHub settings. Highlighter is public, so turning it on would let anyone run code on these Macs.
- VMs can reach the internet, and should be assumed to reach the local network.
- The VM account is `admin` with the password `admin`, which comes from the base image. Don't expose a VM to the network (for example, with Tart's `--net-bridged`).

## Troubleshooting

**Logs**
- On the Mac: `~/Library/Logs/ci-vm-<name>.log`
- In the VM: `tart exec <name> tail -50 /Users/admin/Library/Logs/buildkite-agent.log`

**Get a shell in a VM:** `tart exec -it <name> zsh -l`

**The agent never appears in Buildkite.** It waits until `~/.ci-vm-secrets/token` exists and is readable, and needs `highlighter-deploy` too. If the log mentions an invalid token, check `token`, then run `ci-vms stop` and `ci-vms start`.

**"cocoatype-ci-building is left over from an earlier run".** The image script was interrupted. Run `tart delete cocoatype-ci-building` and try again.

**A VM won't start.** Check that no more than two macOS VMs are running (`ci-vms status`), including any from other apps.

**A VM won't start on a Mac without a screen.** Tart needs someone to have logged in to the Mac's desktop. Turn on automatic login, or log in once over Screen Sharing.

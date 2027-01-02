# Rugix thin-edge.io repository

**Additional recipes and layers for [Rugix](https://rugix.org/).**

To make the recipes and layers available, include the following in your `rugix-bakery.toml`:

```toml
[repositories]
tedge-rugix-core = { git = "https://github.com/thin-edge/tedge-rugix-core.git", branch = "v0.9" }
```

We follow [Cargo's flavor of semantic versioning](https://doc.rust-lang.org/cargo/reference/resolver.html#semver-compatibility).
You can also use the most recent development version by omitting the `branch` property.
Please be aware that this may break your builds if we introduce backwards-incompatible changes.

## Recipes

### fdo

Installs the `fdo` client, which onboards a device to Cumulocity on its first start using [FIDO Device Onboard (FDO)](https://fidoalliance.org/device-onboarding-overview/).
Nobody has to log in to the device.

The recipe does nothing unless it is configured.
To use it:

1. Set the address of the factory server in the `.env` file of your project:

    ```sh
    FDO_MFG_URL=https://factory.example.com

    # Optional: token of the factory server. Without it, the device registers itself
    # if the server allows it
    #FDO_FACTORY_TOKEN=
    ```

    An image with a factory token must not be public, as it exposes the token.

2. Build and flash the image.
   On the first start, the device gets its FDO identity and waits for its owner.

The client is installed from the thin-edge.io community repository.
To use another version, put its Debian package (`fdo_<version>_<arch>.deb`) in the folder `packages` of your project.
The package for `armhf` needs ARMv7, so it does not run on a Raspberry Pi 1 or Zero.

If the server offers a claim code for the device, the code is shown on the console (screen or serial port).
To read it over SSH, run `fdo claim-code`.

#### Status page

Set `FDO_STATUS_PORT=80` (or another port) in the `.env` file to show the progress and the claim code on a web page of the device, so that nobody has to log in or connect a screen.
It needs `fdo` 0.3.0 or later.
Open `http://<device name>.local`, or use the address of the device from your router.
Add the port if it is not 80, for example `http://<device name>.local:8080`.
The command `dns-sd -B _tedge._tcp` (macOS) or `avahi-browse _tedge._tcp` (Linux) lists the devices in the local network.

The page is meant for trials.
Everybody in the local network can read the claim code, and whoever enters it first owns the device.
Nothing can be changed on the page.
It stops five minutes after the device is connected.

#### Name and identity of the device

The device tells the server the output of `tedge-identity` as its name, for example `rpi4-dca632000000`.
The server decides which device ID (external ID) the device gets in Cumulocity, and can use this name for it.
To change the name, replace `/usr/bin/tedge-identity` in your own layer.

The identity is stored in `/var/lib/fdo`, which is kept during firmware updates.
Use `fdo status` and `journalctl -u fdo` to check the progress.

If you build your own layer, add the recipe `tedge-rugix-core/fdo` to it.

## Development

### Prerequisites

Rugix Bakery 0.9 uses rootless Podman by default to build images. Podman must be installed and running before building.

**macOS** — install Podman via Homebrew and initialize a machine:

```sh
brew install podman
podman machine init
# increase the default memory to >= 4GB
podman machine set --memory 4096
podman machine start
```

**Linux** — install Podman via your package manager (e.g. `apt install podman`). Rootless Podman should work out of the box on most distributions without any machine setup.

> **Note:** After upgrading from Rugix v0.8, delete the `.rugix` and `build` directories so they are recreated with the correct ownership for rootless Podman:
> ```sh
> rm -rf .rugix build
> ```

Rugix supports running an image in a VM to facilitate local development (without a device).

To start a local virtual machine, run the following commands:

1. Start the vm (this will build the system image if necessary)

    ```sh
    just start-vm
    ```

2. Open a new console (leaving the previous one running), and connect to the VM

    ```sh
    just connect-vm
    ```

## Known Issues

* After a firmware update, the tedge-agent does not accept a new firmware operations until it is restarted, as it is waiting for the previous operation to be cleared (possibly due to use `tedge reconnect c8y`)

    ```log
    Mar 09 09:46:55 rpi4-d83add90fe56 tedge-agent[831]: 2025-03-09T09:46:55.514655111Z  INFO tedge_agent::operation_workflows::actor: Waiting successful firmware_update operation to be cleared
    ```

If something does not work, then please create a ticket.

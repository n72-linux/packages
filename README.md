# n72-linux APK Package Repository

Signed Alpine Linux (`v3.24`, `armhf`) APK repository for the iPod touch 2G (`N72AP`) Linux port.

## Using on the iPod touch 2G

Systems installed via `n72-install` or recent `n72-alpine` images already include the public signing key at `/etc/apk/keys/n72-linux.rsa.pub` and repository entry in `/etc/apk/repositories`. To update an individual package without reflashing `linux.img`:

```sh
apk update
apk upgrade n72-ui
# or install an optional package:
apk add n72-browser n72-retro
```

Manual setup on an existing device:

```sh
wget -P /etc/apk/keys https://n72-linux.github.io/packages/keys/n72-linux.rsa.pub
echo "https://n72-linux.github.io/packages/v3.24" >> /etc/apk/repositories
apk update
```

## Policy

No proprietary firmware (`n72-firmware` or Apple/Broadcom blobs), private keys, or non-commercial emulator cores (`snes9x*`, `picodrive`, `mame2003_plus`) are ever published here.

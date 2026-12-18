# Local PKGBUILD: run makepkg from the repository checkout.
# For an AUR release, point source= at the tagged tarball instead.
pkgname=ugreen-ctl
pkgver=0.1.0
pkgrel=1
pkgdesc="Control UGREEN Bluetooth headphones from Linux (noise control, equalizer, battery)"
arch=('any')
url="https://github.com/delta-whiplash/ugreen-ctl"
license=('GPL-3.0-only')
depends=('python-dbus' 'python-gobject')
source=("ugreen-ctl" "LICENSE" "docs/PROTOCOL.md")
sha256sums=('SKIP' 'SKIP' 'SKIP')

package() {
    install -Dm755 "$srcdir/ugreen-ctl" "$pkgdir/usr/bin/ugreen-ctl"
    install -Dm644 "$srcdir/LICENSE" "$pkgdir/usr/share/licenses/$pkgname/LICENSE"
    install -Dm644 "$srcdir/docs/PROTOCOL.md" "$pkgdir/usr/share/doc/$pkgname/PROTOCOL.md"
}

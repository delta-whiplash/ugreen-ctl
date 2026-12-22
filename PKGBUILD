# Local PKGBUILD: run makepkg from the repository checkout.
# For an AUR release, point source= at the tagged tarball instead.
pkgname=ugreen-ctl
pkgver=0.1.1
pkgrel=1
pkgdesc="Control UGREEN Bluetooth headphones from Linux (noise control, equalizer, battery)"
arch=('any')
url="https://github.com/delta-whiplash/ugreen-ctl"
license=('GPL-3.0-only')
depends=('python-dbus' 'python-gobject')
source=("ugreen-ctl" "LICENSE" "docs/PROTOCOL.md" "caelestia/UgreenCard.qml" "caelestia/apply-card.py" "packaging/ugreen-ctl-card.hook")
sha256sums=('SKIP' 'SKIP' 'SKIP' 'SKIP' 'SKIP' 'SKIP')

package() {
    install -Dm755 "$srcdir/ugreen-ctl" "$pkgdir/usr/bin/ugreen-ctl"
    install -Dm644 "$srcdir/LICENSE" "$pkgdir/usr/share/licenses/$pkgname/LICENSE"
    install -Dm644 "$srcdir/docs/PROTOCOL.md" "$pkgdir/usr/share/doc/$pkgname/PROTOCOL.md"
    install -Dm644 "$srcdir/caelestia/UgreenCard.qml" "$pkgdir/usr/share/$pkgname/caelestia/UgreenCard.qml"
    install -Dm755 "$srcdir/caelestia/apply-card.py" "$pkgdir/usr/bin/caelestia-ugreen-card"
    install -Dm644 "$srcdir/packaging/ugreen-ctl-card.hook" "$pkgdir/usr/share/libalpm/hooks/ugreen-ctl-card.hook"
}

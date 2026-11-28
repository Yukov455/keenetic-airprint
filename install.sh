#!/bin/sh
# Run on the router (Entware shell) from the repository directory:
#   PRINTER_IP=192.168.1.118 sh install.sh
set -e
export PATH=/opt/bin:/opt/sbin:$PATH
PRINTER_IP="${PRINTER_IP:-192.168.1.118}"
QUEUE=HP_C4500

opkg update
opkg install cups cups-filters ghostscript avahi-daemon dbus

grep -q '^nogroup:' /opt/etc/group || echo 'nogroup:*:65533:' >> /opt/etc/group
grep -q '^netdev:' /opt/etc/group || echo 'netdev:*:999:' >> /opt/etc/group

install -m 755 filter/pdftopcl-hp /opt/lib/cups/filter/pdftopcl-hp
mkdir -p /opt/etc/cups/ppd /opt/etc/avahi/services
install -m 644 ppd/hpc4500-gs.ppd ppd/deskjet-c4500.ppd /opt/etc/cups/ppd/
install -m 644 cups/cupsd.conf cups/cups-files.conf /opt/etc/cups/
install -m 644 avahi/AirPrint-HP_C4500.service /opt/etc/avahi/services/
install -m 755 init.d/S41avahi-takeover init.d/S60cupsd /opt/etc/init.d/

/opt/etc/init.d/S20dbus restart || true
/opt/etc/init.d/S41avahi-takeover start
/opt/etc/init.d/S42avahi-daemon restart
/opt/etc/init.d/S60cupsd restart
sleep 2

lpadmin -x "$QUEUE" 2>/dev/null || true
lpadmin -p "$QUEUE" -E -v "socket://$PRINTER_IP:9100" \
  -P /opt/etc/cups/ppd/hpc4500-gs.ppd -D "HP Photosmart C4500" -o printer-is-shared=true
cupsenable "$QUEUE"
cupsaccept "$QUEUE"
lpstat -p "$QUEUE"
echo "Done. iPhone: Share -> Print -> 'HP Photosmart C4500 @ <router name>'"

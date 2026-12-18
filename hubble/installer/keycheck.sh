#!/sbin/sh
# HubbleROM install options (runs in TWRP/OrangeFox through edify run_program).
# Writes the answers to /tmp/hubble_install.prop. Any failure keeps the safe
# defaults that were extracted to that file before this script ran.
#
# Option "kernel": Vol+ = install the HubbleROM kernel (default)
#                  Vol- = keep the kernel already on the phone

PROP=/tmp/hubble_install.prop
WAIT=10

command -v getevent > /dev/null 2>&1 || exit 0
command -v timeout > /dev/null 2>&1 || exit 0

# One getevent for the whole window: events from other devices (touch,
# sensors, EV_SYN) cannot use up the wait, and no key press falls between
# two getevent launches.
choice="$(timeout "$WAIT" getevent -lq 2> /dev/null | while read -r line; do
    case "$line" in
        *KEY_VOLUMEUP*DOWN*) echo install; break ;;
        *KEY_VOLUMEDOWN*DOWN*) echo keep; break ;;
    esac
done)"

[ -n "$choice" ] && sed -i "s/^kernel=.*/kernel=$choice/" "$PROP"
exit 0

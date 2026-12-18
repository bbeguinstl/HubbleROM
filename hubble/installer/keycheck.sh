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

choice=""
i=0
while [ "$i" -lt "$WAIT" ]; do
    ev="$(timeout 1 getevent -lqc 1 2> /dev/null)"
    case "$ev" in
        *KEY_VOLUMEUP*DOWN*) choice=install; break ;;
        *KEY_VOLUMEDOWN*DOWN*) choice=keep; break ;;
    esac
    i=$((i + 1))
done

[ -n "$choice" ] && sed -i "s/^kernel=.*/kernel=$choice/" "$PROP"
exit 0

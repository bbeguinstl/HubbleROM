# Updating base/

`base/` is a git submodule pinned to one commit of
[bbeguinstl/HubbleROM-Base](https://github.com/bbeguinstl/HubbleROM-Base), branch
`seventeen`, a fork of [At30c/ShitStockModOrSomething](https://github.com/At30c/ShitStockModOrSomething).
Updating it is a deliberate, reviewed change.

First bring the fork up to date with At30c's work (GitHub "Sync fork" button, or):

```bash
git -C base fetch https://github.com/At30c/ShitStockModOrSomething.git seventeen && git -C base log --oneline HEAD..FETCH_HEAD
```

Push that to the fork's `seventeen` branch, then pin the new commit here:

Read what changed, then:

```bash
git -C base checkout FETCH_HEAD && git submodule update --init --recursive base
```

```bash
./hubble.sh prepare
```

`prepare` fails if a file in `patches/base/` no longer applies. Then:

1. Look at the new base file and redo the change by hand.
2. Regenerate the patch with `diff -u a/<file> b/<file>` (paths relative to the base root).
3. Check that the overlay files still match what they replace:
   `overlay/unica/configs/essi.sh` (dispatcher; the base file becomes `essi.base.sh`),
   `overlay/unica/configs/version.sh`.
4. Commit the submodule bump, the patch updates and a CHANGELOG entry together.

Prefer the overlay and HubbleROM modules over new base patches: every base patch is work at
each update.

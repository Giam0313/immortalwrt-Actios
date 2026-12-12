# UZ801 custom firmware

## Validated modem input

The locally retained `modem_original.7z` archive contains 22 files under `modem_original/`: mba.mbn, modem.mdt and modem.b{00,01,02,03,04,05,08,10,11,13,14,15,16,17,18,19,22,23,24,25}.

Archive size: 21924588 bytes.
SHA-256: `065caf6f1704b8638fbfddb38b6303c258fbee3338063d04450d7432f43570df`.

All entries were read successfully. The version B03 is based on the owner's original firmware provenance, not a signature verification.

Do not commit the binary archive, device NV partitions, QCN, SIM data or private configuration to this public repository. Use the archive only in an authorized private build environment. A firmware containing these binaries must not be published publicly without redistribution permission.

## Integration status

The modem startup workaround and LED defaults are in files/etc/uci-defaults/99-uz801-custom; boot LED synchronization is in files/etc/rc.local. The actual B03 package substitution, private build input and full build verification remain pending. Do not interpret this document as an active build hook.

The tested upstream source revision is 7fe583d96eabe34efdc2f764a6f413a56e687eca. Feed revisions and workflow selection still need verification.

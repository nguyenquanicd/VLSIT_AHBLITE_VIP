# AHB-Lite word-invariant big-endian byte lanes

Set `word_invariant_be` on the requester interface and sparse responder before starting traffic. The compact and wide byte services continue to take and return bytes in increasing address order. The setting only changes which bus lane carries each byte. For BE32, byte offsets 0, 1, 2 and 3 in each 32-bit group use lanes 3, 2, 1 and 0 in that group. Group order across a wide bus stays the same. On an 8- or 16-bit modeled port the mapping is constrained to the available lanes.

Use the same setting on a wide monitor's bound interface to mark the physical lanes that were active. Raw requester words and externally serviced responder payloads already represent physical lanes. A physical masked write is split in address order and preserves disabled bytes. Burst shape, alignment and 1 KiB boundaries use addresses independently of lane placement.

For synchronous or asynchronous width adapters, set `SOURCE_BE32` and `DEST_BE32` independently. For example, an eight-byte beat at address 0 on a 64-bit BE32 source uses lanes 3, 2, 1, 0, 7, 6, 5 and 4 for its eight bytes. A 32-bit destination using the default mapping receives the two groups at addresses 0 and 4 in lane order 0, 1, 2 and 3 each. Read assembly applies the inverse mapping. On either port, a selected BE32 mapping takes precedence over that port's whole-bus reversal option.

Set `word_invariant_be` on `ahblite_wide_reg_adapter` to match the active requester interface. The adapter transforms both UVM data bytes and byte enables to physical lanes, and extracts read data in the original map-relative order. The byte-addressed register map keeps its existing data packing convention. For example, a four-byte map access at 0Ch with mask 0101 on a 128-bit bus enables physical lanes 15 and 13. With a two-byte map, addresses 0 and 2 within a word select lanes 3:2 and 1:0 respectively.

The wide monitor snapshots the interface profile on each accepted address phase. The passive register feed uses that observation to convert the physical lane mask and data into address-ordered bytes before slicing register words. Partial and unknown-byte handling use the mapped mask. Configure the passive monitor's interface to match the observed segment. No separate feed setting is required.

[Arm AMBA AHB Protocol Specification, IHI 0033B.b §6.2.3](https://documentation-service.arm.com/static/5f91607cf86e16515cdc3b4b#page=62)

Runtime qualification remains NOT_RUN.

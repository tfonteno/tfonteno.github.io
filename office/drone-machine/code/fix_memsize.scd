// Run this BEFORE s.boot (or before s.reboot if it's already running).
// Increases the server's real-time memory pool so GVerb + PitchShift
// have room to allocate their internal buffers.

(
s.options.memSize = 2**19; // 512 MB (default is only 8192 KB = 8MB)
s.reboot; // if server is already running; use s.boot if it isn't
)

// Then re-run the SynthDef block and re-create ~drone as before.

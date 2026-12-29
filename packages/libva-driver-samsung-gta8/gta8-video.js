// The video decoder of the Samsung Galaxy Tab A8 knows H.264, not VP9 or AV1.
// These are only defaults. A value set in about:config is stronger.
// They have no effect on VP9 while hardware decoding is off.
pref("media.mediasource.vp9.enabled", false);
pref("media.av1.enabled", false);

TARGET_FIRMWARE_PATH="$FW_DIR/$(echo -n "$TARGET_FIRMWARE" | sed 's./._.g' | rev | cut -d "_" -f2- | rev)"
. "$MODPATH/audio_fx.sh"

# Final pass after target/vendor patches and the S711B audio bridge: the
# donor may have added its own vendor SoundAlive/spatializer after stock_blobs
# ran. System FX was already matched in stock_blobs; do not repeat it.
LOG_STEP_IN "- Matching target vendor audio FX libraries"
MATCH_TARGET_AUDIO_FX vendor
REMOVE_DONOR_SPATIALIZER_IF_TARGET_LACKS
LOG_STEP_OUT

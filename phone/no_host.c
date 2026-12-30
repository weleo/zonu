// Stands in for phone/host.m and mac/sound.m in `phone/build.sh check`, which has no phone. The tests pass in the
// time themselves and listen to `App.rings`.
#include <stddef.h>
#include <stdint.h>

int64_t ding_phone_minute(void) { return 0; }
uint32_t ding_phone_dark(void) { return 0; }
void ding_sound_load(uint32_t which, const uint8_t *wav, size_t length) { (void)which, (void)wav, (void)length; }
void ding_sound_play(uint32_t which) { (void)which; }

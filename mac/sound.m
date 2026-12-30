// Plays Zonu's sounds. They belong to what is seen in the same moment, so they wait in memory: a program like
// afplay, started for each of them, would come too late.
#import <AVFAudio/AVFAudio.h>

// For each sound its players. One that is still busy keeps ringing, and another takes its turn.
static NSMutableArray<AVAudioPlayer *> *players[16];

// Starting the loudspeakers can take a moment, and no window should wait for it.
static dispatch_queue_t band(void) {
    static dispatch_queue_t queue;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ queue = dispatch_queue_create("zonu.sound", dispatch_queue_attr_make_with_qos_class(NULL, QOS_CLASS_USER_INTERACTIVE, 0)); });
    return queue;
}

void zonu_sound_load(uint32_t which, const uint8_t *wav, size_t length) {
    NSData *data = [NSData dataWithBytes:wav length:length];
    dispatch_async(band(), ^{
        AVAudioPlayer *player = [[AVAudioPlayer alloc] initWithData:data error:NULL];
        [player prepareToPlay];
        if (player && which < 16) players[which] = [NSMutableArray arrayWithObject:player];
    });
}

void zonu_sound_play(uint32_t which) {
    dispatch_async(band(), ^{
        if (which >= 16 || !players[which]) return;
        for (AVAudioPlayer *player in players[which]) if (!player.playing) { [player play]; return; }
        if (players[which].count >= 4) return;
        AVAudioPlayer *another = [[AVAudioPlayer alloc] initWithData:players[which][0].data error:NULL];
        if (!another) return;
        [players[which] addObject:another];
        [another play];
    });
}

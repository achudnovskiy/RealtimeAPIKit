use strict;
use warnings;

my %fields = (
    'RealtimeSessionCreateRequestGA.audioPayload.inputPayload.noise_reductionPayload' => 0,
    'RealtimeTranscriptionSessionCreateRequestGA.audioPayload.inputPayload.noise_reductionPayload' => 0,
    'RealtimeTranscriptionSessionCreateRequest.input_audio_noise_reductionPayload' => 0,
    'RealtimeTranslationSessionUpdateRequest.audioPayload.inputPayload.noise_reductionPayload' => 0,
    'RealtimeTranslationSessionUpdateRequest.audioPayload.inputPayload.transcriptionPayload' => 0,
);

# Wrap only writable fields. Swift's synthesized Codable omits nil and
# RealtimeNullable encodes an explicit null or the original payload.
while (my $line = <>) {
    $line =~ s{Components\.Schemas\.([\w.]+)\?}{
        my $name = $1;
        my $type = "Components.Schemas.$name";
        exists $fields{$name}
            ? do { $fields{$name}++; "RealtimeNullable<$type>?" }
            : "$type?";
    }ge;
    print $line;
}

for my $field (sort keys %fields) {
    die "Expected a property and initializer parameter for $field\n"
        unless $fields{$field} == 2;
}

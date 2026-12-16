@abstract class_name Record extends Resource


@abstract func record_title() -> String


## Picture shown in record lists: an original's cover, a copy's film.
@abstract func record_image() -> Texture2D


## Melody without defects; a copy's defects come from its own data.
@abstract func record_melody() -> AudioStream

# BANANA RNG 오리지널 사운드

바이옴 9곡, 월드 이벤트 6곡, 오라 획득음 115개, 인터페이스 효과음 3개를 44.1 kHz 스테레오 Ogg Vorbis로 제공합니다. 바이옴·이벤트 곡은 반복 재생용으로 편곡했습니다. `manifest.json`에는 각 파일의 키, 제목, 길이가 들어 있습니다.

## Studio에서 적용

1. Roblox Studio의 **Asset Manager → Import**로 원하는 `.ogg` 파일을 가져옵니다.
2. 경험을 소유한 계정 또는 그룹에서 오디오를 관리합니다. 비공개 자산이라면 Creator Dashboard에서 해당 경험에 사용 권한을 부여합니다.
3. Studio의 **ReplicatedStorage → Banana → AudioIds**에서 각 섹션의 키에 발급된 자산 ID를 숫자로 입력합니다. 예를 들어 `biomes.Grassland`에는 랜턴 과수원 테마, `auras.the_last_banana`에는 The Last Banana의 컷신 음악을 연결합니다.

자산 ID를 지정하기 전에도 지역·이벤트별 음악 모티프와 오라별 획득 큐가 Roblox 기본 사운드 샘플을 사용해 재생됩니다. [Roblox Creator Hub 오디오 가져오기](https://create.roblox.com/docs/audio/assets)

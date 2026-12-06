# BANANA RNG

바나나 제단이 있는 부유 군도를 탐험하며 희귀 오라를 수집하는 Roblox 게임입니다. 9개 바이옴에서 추첨 풀을 바꾸고, 재료를 모아 오라를 제작하거나 진화시켜 개인 박물관에 전시할 수 있습니다.

## Studio에서 열기

1. Roblox Studio의 **File → Open from File**에서 `BANANA-RNG.rbxlx`를 엽니다.
2. **Play**를 누릅니다. 서버가 중앙 광장과 지형을 먼저 생성하고 나머지 지역을 이어서 불러옵니다. Studio 테스트에서는 이벤트와 보스 대기 시간이 짧습니다.
3. **Roll** 또는 **R**로 추첨합니다. **I**로 인벤토리를 열고 **Atlas**에서 바이옴을 선택합니다. 이벤트 오브젝트, 상점, 박물관, 제단에는 월드 상호작용도 있습니다.
4. 거래를 확인하려면 Studio의 **Test** 탭에서 서버와 플레이어 두 명을 실행합니다. 양쪽에서 첫 번째 확인을 마친 뒤 최종 확인합니다. 제안이 변경되면 두 확인이 초기화됩니다.

## 수집과 성장

- 11개 등급에 115종의 오라가 있습니다. 110종은 추첨으로 얻고 5종은 제단에서 제작하거나 진화시킵니다.
- 도감과 인벤토리의 현재 확률은 서버가 바이옴, 이벤트, Luck, 천장을 적용한 결과입니다. 기본 확률은 보너스 없이 조건을 만족했을 때의 기준값입니다.
- Epic, Legendary, Mythical, Divine 이상을 각각 32, 145, 520, 1,500번째 도전까지 획득하지 못하면 해당 등급 이상을 보장합니다. 일부 이벤트 및 최상위 오라는 천장 보정과 초기화에서 제외됩니다.
- 같은 계열의 물약은 강한 효과가 우선합니다. 같은 물약을 추가로 사용하면 유효 시간을 연장할 수 있습니다. 서로 다른 계열은 함께 적용됩니다.
- 첫 획득 오라, 즐겨찾기, 보호 등급은 Auto Sell에서 보관됩니다. 연속 획득과 이전 추첨 기록은 History에서 확인할 수 있습니다.
- 물약, 장비, 도감 보상, 보스, 거래, 서버·글로벌 랭킹을 이용할 수 있습니다. 조작 메뉴와 오라 명칭은 영어이며 일부 설명과 알림은 한국어입니다.

## 프로젝트 구성

`src/Shared`에는 공용 카탈로그 및 아트·오디오 모듈, `src/Server`에는 권한을 가진 추첨·경제·저장·거래 로직, `src/Client`에는 UI와 클라이언트 연출이 있습니다. `default.project.json`으로 Rojo에서 열거나 Python 3으로 장소 파일을 다시 생성할 수 있습니다.

```sh
python3 tools/build_place.py BANANA-RNG.rbxlx
```

## 게시용 설정

- **저장과 글로벌 랭킹**  게시된 테스트 경험에서 저장, 재접속, 다른 서버에서의 랭킹을 확인합니다. Studio의 API 접근을 허용하지 않은 경우에는 해당 Play 세션에서만 유지되는 테스트 저장을 사용합니다.
- **오라 메시**  **Experience Settings → Security → Allow Mesh & Image APIs**를 활성화하면 지원되는 환경에서 오라 곡면 메시를 사용합니다. 기본 장소 파일에는 자산 업로드 없이 작동하는 입체 오라 렌더러도 포함됩니다.
- **오디오**  기본 사운드로 구성한 지역 테마와 획득 연출음을 바로 재생합니다. 패키지의 오리지널 Ogg 133개를 적용하려면 오디오를 게시하고 사용 권한을 부여한 뒤 Studio의 `ReplicatedStorage/Banana/AudioIds`에 ID를 설정합니다. [오디오 파일과 적용 방법](audio/README.md)
- **수익화**  `Config`의 선택한 상품과 패스에 Creator Dashboard에서 발급받은 ID를 입력합니다. 개발자 상품은 확정 장식과 장식 전용 크레딧을 지급합니다. Game Pass는 보관·전시와 Auto Roll 편의 기능을 제공합니다. 결제는 Roblox에서 진행하고 서버가 구매 영수증을 저장합니다.

## 검증 범위

Luau 컴파일 및 Roblox 장소 파일 재읽기와 변환을 확인했습니다. 자동 테스트는 추첨 분포, Luck과 천장, 성장과 제작, 장착 연출 115종, 월드 지형과 상호작용, 서버 권한 검사, 영수증 중복 처리, 거래 롤백과 재접속 복구를 다룹니다. 아래 명령은 압축을 푼 프로젝트 폴더에서 실행합니다.

```sh
lune run tests/verify_rng.luau
lune run tests/progress.luau
lune run tests/main_integration.luau
lune run tests/world_smoke.luau
lune run tests/verify_aura_art.luau
python3 tests/storage_tests.py --luau /path/to/luau
lune run tests/verify_place.luau BANANA-RNG.rbxlx
```

UI 모의 테스트는 휴대폰과 태블릿을 포함한 네 가지 화면 크기에서 메뉴, 조회, 추첨 및 거래 흐름을 점검했습니다. 이 빌드에서는 Roblox Studio 실기기 UI·프레임레이트 테스트, 게시 서버 간 DataStore 테스트, 실제 Robux 결제 테스트가 남아 있습니다.

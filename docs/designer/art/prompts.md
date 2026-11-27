---
summary: 이미지 에셋의 공통 화풍, 에셋별 생성 프롬프트(픽셀 크기, 투명), Steam 공개용 AI 생성 에셋 목록.
keywords: [아트, 이미지, 프롬프트, 에셋, 화풍, Steam, AI 생성]
---
# 이미지 에셋 프롬프트

작가님이 다른 도구로 이미지를 만들고, Claude가 받아서 게임에 넣는다.

**진행 순서**
1. 화면은 먼저 임시 상자로 만든다.
2. 상자마다 아래에 프롬프트를 적는다.
3. 작가님이 생성한 이미지를 보내 주시면, Claude가 크기, 픽셀 격자, 색을 다듬어 `assets/art/`에 넣는다.
4. 다듬어도 안 되는 문제가 있으면 수정 프롬프트를 이 문서에 덧붙인다.

## 공통 스타일

작가님이 보내 주신 참고 그림(해파리 모습의 여성, 10/28)이 기준이다.
- 파스텔 톤의 애니메이션풍 픽셀아트
- 검정이 아닌 색 있는 외곽선
- 2–3단계의 평면 음영
- 큰 픽셀 블록

모든 프롬프트 끝에 아래 문장을 붙인다.

> Anime-style pixel art, soft pastel palette, clean colored outlines (no black outlines), flat cel shading with 2-3 tones per color, crisp hard-edged pixels, no anti-aliasing, no soft gradients, no dithering noise, plain transparent background, single subject centered, no text.

**크기 규칙**
- 게임 화면은 640×360이다.
- 아래의 "게임 속 크기"는 게임 픽셀 기준이다.
- 생성은 그 크기의 4배 정도로 하고, 한 게임 픽셀이 4×4 블록이 되게 그려 달라고 한다. Claude가 1/4로 줄여 격자에 맞춘다.
- 도구가 투명 배경을 못 만들면 단색 배경(예: 순수한 초록 #00FF00)으로 만든다. 배경은 Claude가 뺀다.

## B2: 창구, 일력, 종

### 1. 창구의 일꾼 (상반신)
- **파일:** `assets/art/workers/human_bust.png`
- **게임 속 크기:** 160×190
- **생성 크기:** 640×760
- **배경:** 투명
- **용도:** 창구에서 플레이어를 마주 보는 일꾼. 가슴 위만 보인다.
  - 지금은 공용 일꾼(인간) 한 명만 만든다.
  - 스타일이 정해지면 종족별로 늘리고, 참을성 단계 표정(보통, 초조, 화남)도 따로 만든다(B8).

> Pixel art bust portrait of a fantasy job seeker standing at an office counter window, facing the viewer, visible from the chest up, a young adult human laborer in simple, slightly worn travel clothes (linen shirt, cloth vest, small satchel strap across the chest), neutral polite expression, hands not visible, 160x190 game pixels drawn as 4x4 pixel blocks (640x760 image), head near the top third, shoulders reaching the bottom edge. Anime-style pixel art, soft pastel palette, clean colored outlines (no black outlines), flat cel shading with 2-3 tones per color, crisp hard-edged pixels, no anti-aliasing, no soft gradients, no dithering noise, plain transparent background, single subject centered, no text.

### 2. 일력 (책상 위 달력 종이)
- **파일:** `assets/art/desk/calendar.png`
- **게임 속 크기:** 64×70
- **생성 크기:** 256×280
- **배경:** 투명
- **용도:** 하루에 한 장씩 뜯는 달력 묶음.
  - 날짜 글자(연, 월, 일)는 게임이 위에 쓰므로, 종이는 비워 둔다.
  - 글자가 들어갈 가운데는 밝고 무늬 없이 둔다.

> Pixel art of a small tear-off daily calendar pad lying on a wooden desk, seen from the front, a thick stack of cream-colored paper sheets bound at the top with a dusty red cloth strip and two small brass rings, the top sheet completely blank and plain (no numbers, no text, no lines), a few sheet edges visible at the bottom, 64x70 game pixels drawn as 4x4 pixel blocks (256x280 image). Anime-style pixel art, soft pastel palette, clean colored outlines (no black outlines), flat cel shading with 2-3 tones per color, crisp hard-edged pixels, no anti-aliasing, no soft gradients, no dithering noise, plain transparent background, single subject centered, no text.

#### 2-1. 수정 (10/28): 종이를 틀에 가득 채운다
- **문제:** 첫 결과는 빈 종이가 약 38×30밖에 안 돼서 날짜 글자가 들어가지 않았다.
  - 들어가야 하는 글자: "312년"(12px), "4월"(12px), "10일"(24px 굵게, 가로 약 48)
  - 필요한 공간: 약 58×48
- **목표 배치** (64×70 게임 픽셀 기준. 생성 이미지는 4배인 256×280이다)
  - 고리: y 2–10
  - 붉은 띠: y 8–16, 좌우 끝까지
  - 빈 종이: x 3–60, y 16–63. 좌우 변은 곧게.
  - 아래 종이 단면: y 63–69
- 도구가 이미지 참고 입력을 받으면 첫 결과를 함께 넣고 "same style and colors"라고 덧붙인다.

> Pixel art of a tear-off daily calendar pad seen straight from the front (no perspective, no tilt), filling almost the entire image edge to edge: two small brass rings at the very top, directly below them a dusty red cloth binding strip running the full width, then one large blank cream-colored page that takes up most of the image (about 90% of the width and 70% of the height) with perfectly straight vertical sides, and at the very bottom a thin band of 3-4 stacked sheet edges in slightly darker beige. The top page must be completely empty: no numbers, no text, no lines, no pattern, no shadow in the middle. Minimal transparent margin around the object. 64x70 game pixels drawn as 4x4 pixel blocks (256x280 image). Anime-style pixel art, soft pastel palette, clean colored outlines (no black outlines), flat cel shading with 2-3 tones per color, crisp hard-edged pixels, no anti-aliasing, no soft gradients, no dithering noise, plain transparent background, single subject centered, no text.

- **리사이즈할 때:** 64×70으로 줄일 때는 "최근접 이웃(nearest neighbor)" 방식을 쓴다. 원본 큰 이미지를 그대로 보내 주셔도 된다. 그러면 Claude가 줄인다.

### 3. 종 (다음 분 부르기)
- **파일:** `assets/art/booth/bell.png`
- **게임 속 크기:** 32×32
- **생성 크기:** 128×128
- **배경:** 투명
- **용도:** 누르면 다음 일꾼을 부르는 탁상 종이다.
  - 일꾼이 창구에 있는 동안에는 게임이 흐리게 표시하므로, 그림은 한 장이면 된다.

> Pixel art of a brass desk service bell (round dome bell with a small plunger on top, on a dark wooden base), seen slightly from above, warm golden brass with soft pastel highlights, 32x32 game pixels drawn as 4x4 pixel blocks (128x128 image). Anime-style pixel art, soft pastel palette, clean colored outlines (no black outlines), flat cel shading with 2-3 tones per color, crisp hard-edged pixels, no anti-aliasing, no soft gradients, no dithering noise, plain transparent background, single subject centered, no text.

### 4. 작은 아이콘 (Claude가 직접 그리기 추천)
- **결정 (10/28):** Claude가 직접 그렸다. `tools/pixel_icons.py`에 글자 지도로 있고, 다시 실행하면 `assets/art/icons/`에 PNG가 만들어진다. 색은 일꾼 상반신, 일력, 종 그림에서 가져왔다. AI 생성 에셋이 아니다.
- 해당 아이콘:
  - 대기 일꾼 14×16
  - 인력 슬롯 14×16 (빈 칸과 채운 칸)
  - 승인 확인 카운터 12×16
- 아이콘이 너무 작아서 생성 도구로는 형태가 잘 나오지 않는다. 그래서 Claude가 위 그림들의 팔레트를 뽑아 한 픽셀씩 직접 그리는 쪽을 추천한다.
- 생성 도구로 만들고 싶으시면 아래 프롬프트를 쓴다. 각각 따로 만든다.

> Pixel art icon set on a transparent background, each icon 16x16 game pixels drawn as 8x8 pixel blocks (128x128 image per icon), very simple readable silhouettes: (a) a small person silhouette, head and shoulders, soft blue; (b) an empty dashed picture-frame slot, soft green outline only; (c) the same slot filled with a small person silhouette, soft green; (d) a small cream-colored approval ticket with a red seal mark. Anime-style pixel art, soft pastel palette, clean colored outlines (no black outlines), crisp hard-edged pixels, no anti-aliasing, no text.

## B4: 수첩

수첩은 세 모습이다.
- 책상 가장자리 받침대 칸에 작게 보관된 모습
- 책상 위에 꺼낸 닫힌 표지
- 펼친 한 쪽

글자("수첩", 규칙 내용, 쪽 번호, 버튼)는 게임이 위에 쓰므로, 그림에는 글자를 넣지 않는다. 받침대 칸에 놓인 작은 수첩은 표지 그림을 줄여 쓴다(Claude가 줄인다).

### 5. 수첩 받침대 칸
- **파일:** `assets/art/desk/notebook_tray.png`
- **게임 속 크기:** 56×70
- **생성 크기:** 224×280
- **배경:** 투명
- **용도:** 책상 왼쪽 아래 가장자리의 얕은 받침대 칸이다. 수첩을 보관하는 자리이고, 비어 있을 때도 보인다.

> Pixel art of a small shallow wooden tray slot built into the edge of a desk, seen straight from above, a rectangular recess with a slightly darker wooden floor and a raised rim with a soft highlight on the top edge, empty, 56x70 game pixels drawn as 4x4 pixel blocks (224x280 image). Anime-style pixel art, soft pastel palette, clean colored outlines (no black outlines), flat cel shading with 2-3 tones per color, crisp hard-edged pixels, no anti-aliasing, no soft gradients, no dithering noise, plain transparent background, single subject centered, no text.

### 6. 닫힌 수첩 (표지)
- **파일:** `assets/art/desk/notebook_cover.png`
- **게임 속 크기:** 168×196 (펼친 쪽과 같은 크기)
- **생성 크기:** 672×784
- **배경:** 투명
- **용도:** 받침대 칸에서 책상으로 꺼낸 닫힌 수첩이다. 클릭하면 펼쳐진다. 받침대 칸에서는 이 그림을 40×52로 줄여 쓴다.
  - 표지 가운데에 게임이 "수첩"이라고 쓰므로, 가운데는 무늬 없이 어두운 단색으로 둔다.

> Pixel art of a closed pocket notebook lying flat on a desk, seen straight from above, a worn dark reddish-brown leather cover with stitched edges, rounded corners and a thin cream page edge visible on one side, a small elastic band or ribbon bookmark, the middle of the cover completely plain (no emblem, no text), 168x196 game pixels drawn as 4x4 pixel blocks (672x784 image). Anime-style pixel art, soft pastel palette, clean colored outlines (no black outlines), flat cel shading with 2-3 tones per color, crisp hard-edged pixels, no anti-aliasing, no soft gradients, no dithering noise, plain transparent background, single subject centered, no text.

### 7. 펼친 수첩 (한 쪽)
- **파일:** `assets/art/desk/notebook_page.png`
- **게임 속 크기:** 168×196
- **생성 크기:** 672×784
- **배경:** 투명
- **용도:** 펼친 수첩의 한 쪽이다. 게임이 위에 그 쪽의 내용을 쓰고, 오른쪽 위에 "닫기", 아래쪽에 "이전", 쪽 번호, "다음"을 둔다.
  - 글자가 들어갈 안쪽은 밝고 무늬 없이 둔다(옅은 줄도 넣지 않는다).
  - 모든 쪽이 같은 그림을 쓴다.

> Pixel art of a single open notebook page seen straight from above (no perspective), a tall cream-colored paper page with a slightly darker worn edge, a dark reddish-brown leather binding strip along the left side with small stitches, a thin ribbon bookmark hanging from the top, the writing area of the page completely blank and plain (no lines, no grid, no text, no stains) so text can be printed on it later, 168x196 game pixels drawn as 4x4 pixel blocks (672x784 image). Anime-style pixel art, soft pastel palette, clean colored outlines (no black outlines), flat cel shading with 2-3 tones per color, crisp hard-edged pixels, no anti-aliasing, no soft gradients, no dithering noise, plain transparent background, single subject centered, no text.

## B6: 담당자의 팔

### 8. 담당자의 팔
- **파일:** `assets/art/desk/officer_arm.png`
- **게임 속 크기:** 160×160
- **생성 크기:** 640×640
- **배경:** 투명
- **용도:** 오른쪽 옆에 앉은 담당자가 서류를 건네 달라고 내민 팔이다. 승인한 신청서를 책상 오른쪽으로 가져가면 오른쪽 아래 구석에서 비스듬히 들어온다.
  - 그림 전체를 돌리지 않고 대각선으로 미끄러뜨리므로, 팔의 기울기(45도)는 그림 안에 그려져 있어야 한다.
  - 손바닥 가운데가 왼쪽 위에서 약 (40, 40) 게임 픽셀 자리에 온다. 서류가 그 위에 놓인다.
  - 소매는 오른쪽 아래 구석까지 끊기지 않고 이어져야 한다.

> Pixel art of a human forearm and open hand reaching across a desk, seen straight from above, the arm running diagonally at 45 degrees from the bottom-right corner of the image up to the hand in the upper left, the hand palm-up and relaxed with fingers slightly spread and pointing to the upper left, as if waiting to be handed a paper, the palm centered about one quarter of the way across and down the image, a bare forearm with a cream knitted sweater sleeve with a ribbed cuff, the sleeve running off the bottom-right corner of the image with no end visible, no shadow on the ground, 160x160 game pixels drawn as 4x4 pixel blocks (640x640 image). Anime-style pixel art, soft pastel palette, clean colored outlines (no black outlines), flat cel shading with 2-3 tones per color, crisp hard-edged pixels, no anti-aliasing, no soft gradients, no dithering noise, plain transparent background, no text.

## AI 생성 에셋 목록 (Steam 신고용)
Steam은 출시할 때 AI로 생성한 콘텐츠를 신고하게 되어 있다. 게임에 넣은 생성 이미지는 여기에 적는다.

| 파일 | 만든 날 | 도구 | 비고 |
|---|---|---|---|
| `assets/art/workers/human_bust.png` | 10/28 | 작가님의 생성 도구 | 작가님이 160×190으로 줄이고 직접 보정. 16색, 투명 배경. 모든 일꾼이 같이 쓰는 임시 상반신. |
| `assets/art/desk/calendar.png` | 10/28 | 작가님의 생성 도구 | 수정 프롬프트(2-1)로 다시 생성, 작가님이 60×76으로 보정. Claude가 종이 가운데를 14픽셀 늘려 60×90으로 만듦(글자 간격). 16색, 투명 배경. 빈 종이는 x 6–53, y 18–79. |
| `assets/art/booth/bell.png` | 10/28 | 작가님의 생성 도구 | 128×128 원본(픽셀 격자 없음, 1515색)을 Claude가 잘라 30픽셀 너비로 줄이고 9색, 투명도 0/255, 1픽셀 테두리로 정리. 32×32. |

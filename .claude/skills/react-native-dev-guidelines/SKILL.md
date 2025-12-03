---
name: react-native-dev-guidelines
description: React Native 개발 가이드라인 (iOS 전용). 컴포넌트 패턴, Reanimated v4 애니메이션, Gesture Handler, Turbo Native Module, 성능 최적화 패턴을 다룹니다. JS Thread vs UI Thread 사용 기준, 타입 단언 지양, 축약어 지양 등의 코드 스타일 가이드라인을 포함합니다.
---

# React Native 개발 가이드라인

## 목적

이 스킬은 React Native 프로젝트의 개발 가이드라인을 제공합니다. iOS 전용 앱 개발에 집중하며, Reanimated v4, Gesture Handler, Turbo Native Module 등의 패턴을 다룹니다.

## 스킬 자동 활성화 조건

다음 키워드 언급 시 자동 활성화:
- 컴포넌트, 애니메이션, 제스처, 네이티브 모듈
- 화면, 스크린, UI, 레이아웃
- 리애니메이티드, 워클릿, 공유 값

---

## 플랫폼 가이드라인

**iOS 전용**: 현재 Android 환경은 제공하지 않습니다. iOS에 집중하세요.

---

## Reanimated v4 애니메이션 가이드라인

### 기본 원칙
- `worklet` 함수는 UI 스레드에서 실행됩니다
- `useSharedValue`로 애니메이션 상태를 관리합니다
- `useAnimatedStyle`로 스타일을 애니메이트합니다

### 중요: Deprecated API
- **`runOnJS`는 deprecated됨** → `scheduledOnRN` 사용할 것

```typescript
// BAD - deprecated
runOnJS(callback)(value);

// GOOD - use scheduledOnRN
scheduledOnRN(callback)(value);
```

---

## JS Thread vs UI Thread 사용 기준

### JS Thread 사용 (React state + props 기반)

다음 항목들은 원칙적으로 JS Thread 기반으로 구현합니다:

- 화면 구조/레이아웃 변경
- 일반적인 상태 변화에 따른 UI 업데이트
- 로딩/에러/빈 상태 표시
- 버튼 활성/비활성, 토글, 입력값에 따른 뷰 변경
- 복잡하지 않은 애니메이션
- 성능에 민감하지 않은 단순 fade, opacity, height 변화 등
- 화면 전환 시 기본적인 트랜지션

**이유:**
- React state를 유일한 진실(source of truth)로 유지할 수 있다
- 테스트, 리팩터링, 유지보수가 쉽다
- iOS/Android 공통 로직으로 다루기 좋다

### UI Thread 사용 (Reanimated worklet 기반)

다음 항목들은 UI Thread에서 직접/주도적으로 처리합니다:

- 고프레임 애니메이션 / 제스처
- 스크롤 연동 애니메이션
- 스와이프, 드래그, 패닝, pinch-zoom 등 제스처
- 바텀시트, 모달 드래그 인터랙션
- 물리 기반(스프링, 관성) 애니메이션

**권장 도구:**
- react-native-reanimated (worklet, UI thread 애니메이션)
- react-native-gesture-handler (UI thread 제스처 처리)

**이유:**
- JS Thread가 바쁘거나 일시적으로 멈춰도 UI Thread 애니메이션은 계속 부드럽게 유지
- 60fps 이상의 UX가 중요한 영역에서 프레임 드랍 최소화

### JS Thread가 자주 바쁜 앱 구조에서의 권장사항

다음과 같은 환경에서는 애니메이션/제스처를 UI Thread에서 처리하여 UX를 보호합니다:

- 실시간 데이터 스트림 (WebSocket, 폴링 등)
- 대량 데이터 처리, 복잡한 계산 로직
- 여러 스크린이 동시에 로직을 수행하는 구조

---

## 코드 스타일 가이드라인

### 타입 단언 지양

`as Type` 사용을 지양합니다. 타입 단언이 필요한 경우 **반영 전 사용자에게 확인을 요청**합니다.

```typescript
// BAD - 타입 단언 사용
const value = someValue as SomeType;

// GOOD - 타입 가드 사용
if (isSomeType(someValue)) {
  const value = someValue;
}

// GOOD - 제네릭 사용
const value = getValue<SomeType>();
```

### 축약어 지양

변수명, 함수명 등에서 축약어 사용을 금지합니다. 명확한 전체 단어를 사용합니다.

```typescript
// BAD - 축약어 사용
const btn = <Button />;
const idx = 0;
const arr = [];
const cb = () => {};

// GOOD - 전체 단어 사용
const button = <Button />;
const index = 0;
const items = [];
const callback = () => {};
```

---

## 상세 리소스

더 자세한 내용은 resources 디렉토리의 파일들을 참조하세요:

- **reanimated-patterns.md**: Reanimated 상세 패턴
- **gesture-handler.md**: Gesture Handler 패턴
- **native-modules.md**: Turbo Module 가이드 (iOS)
- **performance.md**: 성능 최적화 패턴

---

## 빠른 참조

| 상황 | Thread | 도구 |
|------|--------|------|
| 레이아웃 변경 | JS | React state |
| 로딩/에러 상태 | JS | React state |
| 단순 애니메이션 | JS | React state + opacity/height |
| 제스처 기반 애니메이션 | UI | Reanimated + Gesture Handler |
| 스크롤 연동 | UI | useAnimatedScrollHandler |
| pinch-zoom | UI | Gesture.Pinch() |
| 스프링 애니메이션 | UI | withSpring |

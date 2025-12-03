# Gesture Handler 패턴

## 기본 구조

### Gesture 객체 사용

```typescript
import { Gesture, GestureDetector } from 'react-native-gesture-handler';
import Animated, { useSharedValue, useAnimatedStyle } from 'react-native-reanimated';

function DraggableComponent() {
  const translateX = useSharedValue(0);
  const translateY = useSharedValue(0);

  const panGesture = Gesture.Pan()
    .onUpdate((event) => {
      translateX.value = event.translationX;
      translateY.value = event.translationY;
    })
    .onEnd(() => {
      translateX.value = withSpring(0);
      translateY.value = withSpring(0);
    });

  const animatedStyle = useAnimatedStyle(() => ({
    transform: [
      { translateX: translateX.value },
      { translateY: translateY.value },
    ],
  }));

  return (
    <GestureDetector gesture={panGesture}>
      <Animated.View style={animatedStyle}>
        <Content />
      </Animated.View>
    </GestureDetector>
  );
}
```

## Pinch-to-Zoom

```typescript
function PinchZoomComponent() {
  const scale = useSharedValue(1);
  const savedScale = useSharedValue(1);

  const pinchGesture = Gesture.Pinch()
    .onUpdate((event) => {
      scale.value = savedScale.value * event.scale;
    })
    .onEnd(() => {
      savedScale.value = scale.value;
    });

  const animatedStyle = useAnimatedStyle(() => ({
    transform: [{ scale: scale.value }],
  }));

  return (
    <GestureDetector gesture={pinchGesture}>
      <Animated.View style={animatedStyle}>
        <Image source={imageSource} />
      </Animated.View>
    </GestureDetector>
  );
}
```

## 복합 제스처

### Simultaneous (동시 실행)

```typescript
const panGesture = Gesture.Pan();
const pinchGesture = Gesture.Pinch();

const composedGesture = Gesture.Simultaneous(panGesture, pinchGesture);

return (
  <GestureDetector gesture={composedGesture}>
    <Animated.View />
  </GestureDetector>
);
```

### Exclusive (배타적)

```typescript
const tapGesture = Gesture.Tap();
const doubleTapGesture = Gesture.Tap().numberOfTaps(2);

// 더블탭이 우선, 실패 시 싱글탭 실행
const composedGesture = Gesture.Exclusive(doubleTapGesture, tapGesture);
```

### Race (경쟁)

```typescript
const horizontalPan = Gesture.Pan().activeOffsetX([-10, 10]);
const verticalPan = Gesture.Pan().activeOffsetY([-10, 10]);

// 먼저 활성화된 제스처만 실행
const composedGesture = Gesture.Race(horizontalPan, verticalPan);
```

## 스와이프 액션

```typescript
function SwipeableRow() {
  const translateX = useSharedValue(0);
  const ACTION_WIDTH = 80;

  const panGesture = Gesture.Pan()
    .activeOffsetX([-10, 10])
    .onUpdate((event) => {
      translateX.value = clamp(event.translationX, -ACTION_WIDTH, 0);
    })
    .onEnd((event) => {
      const shouldOpen = event.translationX < -ACTION_WIDTH / 2;
      translateX.value = withSpring(shouldOpen ? -ACTION_WIDTH : 0);
    });

  return (
    <GestureDetector gesture={panGesture}>
      <Animated.View style={[styles.row, animatedStyle]}>
        <Content />
      </Animated.View>
    </GestureDetector>
  );
}
```

## 바텀시트 패턴

```typescript
function BottomSheet() {
  const translateY = useSharedValue(0);
  const SNAP_POINTS = [0, -200, -400]; // 닫힘, 중간, 열림

  const panGesture = Gesture.Pan()
    .onUpdate((event) => {
      translateY.value = event.translationY;
    })
    .onEnd((event) => {
      // 가장 가까운 snap point로 이동
      const closestPoint = SNAP_POINTS.reduce((prev, curr) =>
        Math.abs(curr - translateY.value) < Math.abs(prev - translateY.value)
          ? curr
          : prev
      );
      translateY.value = withSpring(closestPoint);
    });

  return (
    <GestureDetector gesture={panGesture}>
      <Animated.View style={[styles.sheet, animatedStyle]}>
        <SheetContent />
      </Animated.View>
    </GestureDetector>
  );
}
```

## 제스처 상태 관리

```typescript
const panGesture = Gesture.Pan()
  .onBegin(() => {
    // 제스처 시작
  })
  .onStart(() => {
    // 활성화 조건 충족
  })
  .onUpdate((event) => {
    // 제스처 업데이트
  })
  .onEnd((event) => {
    // 제스처 종료
  })
  .onFinalize(() => {
    // 정리 작업
  });
```

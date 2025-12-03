# Reanimated v4 패턴

## 기본 구조

### Shared Value 사용

```typescript
import { useSharedValue, useAnimatedStyle, withSpring } from 'react-native-reanimated';

function AnimatedComponent() {
  const translateX = useSharedValue(0);

  const animatedStyle = useAnimatedStyle(() => {
    return {
      transform: [{ translateX: translateX.value }],
    };
  });

  return <Animated.View style={animatedStyle} />;
}
```

### Worklet 함수

```typescript
// worklet 디렉티브가 필요한 경우
const calculatePosition = (value: number) => {
  'worklet';
  return value * 2;
};
```

## UI Thread → JS Thread 통신

### scheduledOnRN 사용 (권장)

`runOnJS`는 deprecated되었습니다. `scheduledOnRN`을 사용하세요.

```typescript
import { scheduledOnRN } from 'react-native-reanimated';

const onAnimationComplete = (finalValue: number) => {
  console.log('Animation completed:', finalValue);
  // React state 업데이트 등 JS 작업
};

const animatedGestureHandler = useAnimatedGestureHandler({
  onEnd: (event) => {
    'worklet';
    // UI Thread에서 실행 후 JS로 전달
    scheduledOnRN(onAnimationComplete)(event.translationX);
  },
});
```

## 스크롤 연동 애니메이션

### useAnimatedScrollHandler

```typescript
import { useAnimatedScrollHandler, useSharedValue } from 'react-native-reanimated';

function ScrollAnimatedComponent() {
  const scrollY = useSharedValue(0);

  const scrollHandler = useAnimatedScrollHandler({
    onScroll: (event) => {
      scrollY.value = event.contentOffset.y;
    },
  });

  const headerStyle = useAnimatedStyle(() => {
    return {
      opacity: interpolate(scrollY.value, [0, 100], [1, 0]),
    };
  });

  return (
    <Animated.ScrollView onScroll={scrollHandler}>
      <Animated.View style={headerStyle}>
        <Header />
      </Animated.View>
    </Animated.ScrollView>
  );
}
```

## 물리 기반 애니메이션

### withSpring

```typescript
// 기본 스프링
translateX.value = withSpring(100);

// 커스텀 설정
translateX.value = withSpring(100, {
  damping: 15,
  stiffness: 100,
  mass: 1,
});
```

### withDecay (관성)

```typescript
import { withDecay } from 'react-native-reanimated';

// 제스처 종료 후 관성 애니메이션
const onGestureEnd = (velocity: number) => {
  'worklet';
  translateX.value = withDecay({
    velocity,
    clamp: [0, 300], // 범위 제한
  });
};
```

## Clamp 및 Interpolate

```typescript
import { interpolate, clamp } from 'react-native-reanimated';

// Interpolate: 값 매핑
const opacity = interpolate(scrollY.value, [0, 100], [1, 0]);

// Clamp: 범위 제한
const clampedValue = clamp(value, 0, 100);
```

## 성능 최적화

### useDerivedValue

다른 shared value에서 파생된 값을 계산할 때 사용합니다.

```typescript
import { useDerivedValue } from 'react-native-reanimated';

const scale = useDerivedValue(() => {
  return interpolate(progress.value, [0, 1], [1, 1.5]);
});
```

### useAnimatedReaction

값 변화에 반응하여 부작용을 실행할 때 사용합니다.

```typescript
import { useAnimatedReaction } from 'react-native-reanimated';

useAnimatedReaction(
  () => scrollY.value > 100,
  (isScrolledPast, previousValue) => {
    if (isScrolledPast !== previousValue) {
      // 스크롤 위치 변화에 따른 처리
    }
  }
);
```

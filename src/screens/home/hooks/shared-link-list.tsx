import { useScrollUpActive } from '@/screens/home/hooks/use-scroll-up-active';
import { NAVIGATION_BAR_HEIGHT } from '@/screens/home/scroll-navigation-bar';
import React from 'react';
import { StyleSheet, useColorScheme, useWindowDimensions } from 'react-native';
import Animated, {
  LinearTransition,
  useAnimatedScrollHandler,
  useSharedValue,
  useAnimatedStyle,
  Easing,
  withTiming,
  withSequence,
} from 'react-native-reanimated';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { Gesture, GestureDetector } from 'react-native-gesture-handler';
import { COLORS } from '@/constants/colors';

const GRID_LAYOUT = {
  SMALL: 1,
  MEDIUM: 3,
  LARGE: 5,
} as const;

const GRID_SPACING = 2;
const SCROLL_THROTTLE = 16;

const PINCH_VISUAL_MIN = 0.98;
const PINCH_VISUAL_MAX = 1.04;
const PINCH_NEXT_THRESHOLD = 1.03;
const PINCH_PREV_THRESHOLD = 0.99;

const SharedLinkList = () => {
  const isDarkMode = useColorScheme() === 'dark';

  const insets = useSafeAreaInsets();

  const { isActive } = useScrollUpActive();
  const prevContentOffsetY = useSharedValue(0);

  const { width: screenWidth } = useWindowDimensions();
  const gridShareValue = useSharedValue<
    (typeof GRID_LAYOUT)[keyof typeof GRID_LAYOUT]
  >(GRID_LAYOUT.MEDIUM);

  const containerScale = useSharedValue(1);
  const pinchScale = useSharedValue(1);
  const containerCombinedStyle = useAnimatedStyle(() => ({
    transform: [{ scale: containerScale.value * pinchScale.value }],
  }));

  const onScroll = useAnimatedScrollHandler({
    onScroll: event => {
      const positiveOffsetY = Math.max(event.contentOffset.y, 0);
      const positivePrevOffsetY = Math.max(prevContentOffsetY.value, 0);

      const isScrollingUp = positivePrevOffsetY - positiveOffsetY >= 0;

      isActive.value = isScrollingUp;

      prevContentOffsetY.value = event.contentOffset.y;
    },
  });

  const itemStyle = useAnimatedStyle(() => {
    const horizontalPadding = GRID_SPACING * 2;
    const availableWidth = screenWidth - horizontalPadding;
    const spacing = GRID_SPACING;
    const grid = gridShareValue.value;
    const size = Math.floor((availableWidth - spacing * (grid - 1)) / grid);

    return {
      width: size,
      height: size,
      marginRight: GRID_SPACING,
      marginBottom: GRID_SPACING,
    };
  }, [screenWidth]);

  const suckIn = () => {
    'worklet';
    containerScale.value = withSequence(
      withTiming(0.96, { duration: 120 }),
      withTiming(1, { duration: 330, easing: Easing.bezier(0.2, 0.8, 0.2, 1) }),
    );
  };

  const pinchZoomIn = () => {
    'worklet';
    const grid = gridShareValue.value;

    if (grid === GRID_LAYOUT.LARGE) {
      suckIn();
      gridShareValue.value = GRID_LAYOUT.MEDIUM;
      return;
    }

    if (grid === GRID_LAYOUT.MEDIUM) {
      suckIn();
      gridShareValue.value = GRID_LAYOUT.SMALL;
      return;
    }
  };

  const pinchZoomOut = () => {
    'worklet';
    const grid = gridShareValue.value;

    if (grid === GRID_LAYOUT.SMALL) {
      suckIn();
      gridShareValue.value = GRID_LAYOUT.MEDIUM;
      return;
    }

    if (grid === GRID_LAYOUT.MEDIUM) {
      suckIn();
      gridShareValue.value = GRID_LAYOUT.LARGE;
      return;
    }
  };

  const pinch = Gesture.Pinch()
    .onUpdate(e => {
      pinchScale.value = rubberClamp(
        e.scale,
        PINCH_VISUAL_MIN,
        PINCH_VISUAL_MAX,
      );
    })
    .onEnd(() => {
      const scale = pinchScale.value;
      pinchScale.value = withTiming(1, { duration: 150 });
      if (scale > PINCH_NEXT_THRESHOLD) {
        pinchZoomIn();
        return;
      }
      if (scale < PINCH_PREV_THRESHOLD) {
        pinchZoomOut();
        return;
      }
    });

  return (
    <GestureDetector gesture={pinch}>
      <Animated.FlatList
        scrollEventThrottle={SCROLL_THROTTLE}
        style={[styles.list, containerCombinedStyle]}
        data={new Array(50).fill(0)}
        renderItem={() => (
          <Animated.View
            layout={LinearTransition.duration(450).easing(
              Easing.bezier(0.2, 0.8, 0.2, 1),
            )}
            style={[styles.itemBase, itemStyle]}
          />
        )}
        onScroll={onScroll}
        contentContainerStyle={{
          paddingTop: NAVIGATION_BAR_HEIGHT + insets.top,
          flexWrap: 'wrap',
          flexDirection: 'row',
          backgroundColor: isDarkMode ? COLORS.BLACK : COLORS.WHITE,
        }}
      />
    </GestureDetector>
  );
};

const rubberClamp = (x: number, min: number, max: number, c = 0.12) => {
  'worklet';

  // 아래로 벗어나면 압축
  if (x < min) {
    return min + (x - min) * c;
  }

  // 위로 벗어나면 압축
  if (x > max) {
    return max + (x - max) * c;
  }

  return x;
};

const styles = StyleSheet.create({
  list: {
    flex: 1,
  },
  itemBase: {
    backgroundColor: '#FFFFFF',
    overflow: 'hidden',
    borderCurve: 'continuous',
  },
});

export default SharedLinkList;

import { COLORS } from '@/constants/colors';
import { useScrollUpActive } from '@/screens/home/hooks/use-scroll-up-active';
import { NAVIGATION_BAR_HEIGHT } from '@/screens/home/scroll-navigation-bar';
import { FlashList } from '@shopify/flash-list';
import React, { useMemo, useState } from 'react';
import {
  Image,
  StyleSheet,
  useColorScheme,
  useWindowDimensions,
} from 'react-native';
import { Gesture, GestureDetector } from 'react-native-gesture-handler';
import Animated, {
  Easing,
  LinearTransition,
  useAnimatedReaction,
  useAnimatedScrollHandler,
  useAnimatedStyle,
  useSharedValue,
  withSequence,
  withTiming,
} from 'react-native-reanimated';
import { scheduleOnRN } from 'react-native-worklets';
import { useSafeAreaInsets } from 'react-native-safe-area-context';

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

const AnimatedImage = Animated.createAnimatedComponent(Image);
const AnimatedList = Animated.createAnimatedComponent(FlashList);

const SharedLinkList = () => {
  const isDarkMode = useColorScheme() === 'dark';
  const insets = useSafeAreaInsets();

  const { isActive } = useScrollUpActive();
  const prevContentOffsetY = useSharedValue(0);

  const { width: screenWidth } = useWindowDimensions();
  const [gridState, setGridState] = useState<
    (typeof GRID_LAYOUT)[keyof typeof GRID_LAYOUT]
  >(GRID_LAYOUT.MEDIUM);
  const gridSharedValue = useSharedValue<
    (typeof GRID_LAYOUT)[keyof typeof GRID_LAYOUT]
  >(GRID_LAYOUT.MEDIUM);

  useAnimatedReaction(
    () => gridSharedValue.value,
    (current, previous) => {
      if (current !== previous) {
        scheduleOnRN(setGridState, current);
      }
    },
  );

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

  const itemSize = useMemo(() => {
    const horizontalPadding = GRID_SPACING * 2;
    const availableWidth = screenWidth - horizontalPadding;
    const spacing = GRID_SPACING;
    const size = Math.floor(
      (availableWidth - spacing * (gridState - 1)) / gridState,
    );
    return size;
  }, [screenWidth, gridState]);

  const itemStyle = useMemo(
    () => ({
      width: itemSize,
      height: itemSize,
      marginRight: GRID_SPACING,
      marginBottom: GRID_SPACING,
    }),
    [itemSize],
  );

  const suckIn = () => {
    'worklet';
    containerScale.value = withSequence(
      withTiming(0.96, { duration: 120 }),
      withTiming(1, { duration: 330, easing: Easing.bezier(0.2, 0.8, 0.2, 1) }),
    );
  };

  const pinchZoomIn = () => {
    'worklet';
    const grid = gridSharedValue.value;

    if (grid === GRID_LAYOUT.LARGE) {
      suckIn();
      gridSharedValue.value = GRID_LAYOUT.MEDIUM;
      return;
    }

    if (grid === GRID_LAYOUT.MEDIUM) {
      suckIn();
      gridSharedValue.value = GRID_LAYOUT.SMALL;
      return;
    }
  };

  const pinchZoomOut = () => {
    'worklet';
    const grid = gridSharedValue.value;

    if (grid === GRID_LAYOUT.SMALL) {
      suckIn();
      gridSharedValue.value = GRID_LAYOUT.MEDIUM;
      return;
    }

    if (grid === GRID_LAYOUT.MEDIUM) {
      suckIn();
      gridSharedValue.value = GRID_LAYOUT.LARGE;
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
      <AnimatedList
        horizontal={false}
        scrollEventThrottle={SCROLL_THROTTLE}
        style={[styles.list, containerCombinedStyle]}
        data={new Array(51).fill(0)}
        numColumns={gridState}
        renderItem={() => (
          <AnimatedImage
            layout={LinearTransition.duration(450).easing(
              Easing.bezier(0.2, 0.8, 0.2, 1),
            )}
            style={[itemStyle]}
            source={{
              uri: 'https://scontent-icn2-1.cdninstagram.com/v/t51.82787-15/583886641_17951013312058600_1596901585849869719_n.jpg?stp=c288.0.864.864a_dst-jpg_e35_s640x640_tt6&_nc_cat=102&ccb=7-5&_nc_sid=18de74&efg=eyJlZmdfdGFnIjoiQ0FST1VTRUxfSVRFTS5iZXN0X2ltYWdlX3VybGdlbi5DMyJ9&_nc_ohc=qUvD-FqCE4oQ7kNvwF9U64d&_nc_oc=Adk7Y5V1z4pSjUydssjY2g0LVyY8UQPeKBwO5J5oEwbuuZHVLGjT_jTGxme054tPAWo&_nc_zt=23&_nc_ht=scontent-icn2-1.cdninstagram.com&_nc_gid=nX9_7EDLs4xpydijIZKxww&oh=00_AfjJTQ7EIMFpvCDiQ3SXK1I4qJvgiB72orTWWLA75OsyCQ&oe=6928FF8A',
            }}
          />
        )}
        onScroll={onScroll}
        contentContainerStyle={{
          paddingTop: NAVIGATION_BAR_HEIGHT + insets.top,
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

import { useScrollUpActive } from '@/screens/home/hooks/use-scroll-up-active';
import ScrollNavigationBar, {
  NAVIGATION_BAR_HEIGHT,
} from '@/screens/home/scroll-navigation-bar';
import NativeShareLink from '@/specs/NativeShareLink';
import { useEffect, useRef } from 'react';
import { AppState, AppStateStatus, StyleSheet, View } from 'react-native';
import Animated, {
  useAnimatedScrollHandler,
  useSharedValue,
} from 'react-native-reanimated';
import { useSafeAreaInsets } from 'react-native-safe-area-context';

const SCROLL_THROTTLE = 16;

const HomeScreen = () => {
  const appState = useRef(AppState.currentState);

  const insets = useSafeAreaInsets();
  const { isActive } = useScrollUpActive();
  const prevContentOffsetY = useSharedValue(0);

  const getSharedLink = async () => {
    const data = await NativeShareLink?.getPendingSharedLinks();
    console.log('SHARED LINK: ', data);
    return data;
  };

  const changeAppState = (nextAppState: AppStateStatus) => {
    const isAppActive =
      appState.current.match(/inactive|background/) &&
      nextAppState === 'active';

    if (isAppActive) {
      getSharedLink();
    }
    appState.current = nextAppState;
  };

  const onScroll = useAnimatedScrollHandler({
    onScroll: event => {
      const positiveOffsetY = Math.max(event.contentOffset.y, 0);
      const positivePrevOffsetY = Math.max(prevContentOffsetY.value, 0);

      const isScrollingUp = positivePrevOffsetY - positiveOffsetY >= 0;

      isActive.value = isScrollingUp;

      prevContentOffsetY.value = event.contentOffset.y;
    },
  });

  useEffect(() => {
    const subscription = AppState.addEventListener('change', changeAppState);
    return () => {
      subscription.remove();
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  return (
    <View style={styles.container}>
      <ScrollNavigationBar />
      <Animated.FlatList
        scrollEventThrottle={SCROLL_THROTTLE}
        style={styles.list}
        data={new Array(50).fill(0)}
        renderItem={() => <View style={[styles.listItem]} />}
        onScroll={onScroll}
        contentContainerStyle={{
          paddingTop: NAVIGATION_BAR_HEIGHT + insets.top,
        }}
      />
    </View>
  );
};

const styles = StyleSheet.create({
  container: {
    flex: 1,
  },
  list: {
    flex: 1,
  },
  listItem: {
    borderBottomWidth: 1,
    height: 100,
    backgroundColor: 'blue',
  },
});

export default HomeScreen;

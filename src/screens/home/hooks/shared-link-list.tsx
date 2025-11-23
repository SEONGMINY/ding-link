import { NAVIGATION_BAR_HEIGHT } from '@/screens/home/scroll-navigation-bar';
import { StyleSheet } from 'react-native';
import Animated, {
  useAnimatedScrollHandler,
  useSharedValue,
} from 'react-native-reanimated';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { useScrollUpActive } from '../hooks/use-scroll-up-active';

const SCROLL_THROTTLE = 16;

const SharedLinkList = () => {
  const insets = useSafeAreaInsets();
  const { isActive } = useScrollUpActive();
  const prevContentOffsetY = useSharedValue(0);

  const onScroll = useAnimatedScrollHandler({
    onScroll: event => {
      const positiveOffsetY = Math.max(event.contentOffset.y, 0);
      const positivePrevOffsetY = Math.max(prevContentOffsetY.value, 0);

      const isScrollingUp = positivePrevOffsetY - positiveOffsetY >= 0;

      isActive.value = isScrollingUp;

      prevContentOffsetY.value = event.contentOffset.y;
    },
  });

  return (
    <Animated.FlatList
      scrollEventThrottle={SCROLL_THROTTLE}
      style={styles.list}
      data={new Array(50).fill(0)}
      renderItem={() => <Animated.View style={[styles.listItem]} />}
      onScroll={onScroll}
      contentContainerStyle={{
        paddingTop: NAVIGATION_BAR_HEIGHT + insets.top,
      }}
    />
  );
};

const styles = StyleSheet.create({
  list: {
    flex: 1,
  },
  listItem: {
    borderBottomWidth: 1,
    height: 100,
    backgroundColor: 'blue',
  },
});

export default SharedLinkList;

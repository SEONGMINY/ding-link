import Badge from '@/ui/badge';
import { useScrollUpActive } from '@/screens/home/hooks/use-scroll-up-active';
import { ScrollView, StyleSheet, useColorScheme } from 'react-native';
import Animated, {
  useAnimatedStyle,
  withSpring,
} from 'react-native-reanimated';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { COLORS } from '@/constants/colors';

export const NAVIGATION_BAR_HEIGHT = 50;
export const TRANSITION_DURATION = 300;

const DUMP = ['전체', '여행', '맛집', '숙소', '지역', '개발&테스트', '폴더1'];

const ScrollNavigationBar = () => {
  const { top } = useSafeAreaInsets();
  const { isActive } = useScrollUpActive();
  const isDarkMode = useColorScheme() === 'dark';

  const CONTAINER_HEIGHT = NAVIGATION_BAR_HEIGHT + top;

  const backgroundColor = isDarkMode ? COLORS.BLACK : COLORS.WHITE;

  const animationContainerStyle = useAnimatedStyle(() => {
    return {
      transform: [
        {
          translateY: withSpring(isActive.value ? 0 : -CONTAINER_HEIGHT, {
            duration: TRANSITION_DURATION,
          }),
        },
      ],
    };
  }, [top]);

  const safeSpaceStyle = {
    height: CONTAINER_HEIGHT,
    paddingTop: top,
    zIndex: 10,
  };

  return (
    <Animated.View
      style={[
        styles.container,
        animationContainerStyle,
        safeSpaceStyle,
        { backgroundColor },
      ]}
    >
      <ScrollView
        showsHorizontalScrollIndicator={false}
        horizontal
        contentContainerStyle={[styles.badgeContainer, { backgroundColor }]}
      >
        {DUMP.map(item => (
          <Badge key={item} isActive={item === '전체'} label={item} />
        ))}
      </ScrollView>
    </Animated.View>
  );
};

export default ScrollNavigationBar;

const styles = StyleSheet.create({
  container: {
    width: '100%',
    position: 'absolute',
    gap: 8,
    top: 0,
    left: 0,
    right: 0,
  },
  badgeContainer: {
    gap: 8,
    alignItems: 'center',
    paddingHorizontal: 16,
  },
});

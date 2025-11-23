import SharedLinkList from '@/screens/home/hooks/shared-link-list';
import ScrollNavigationBar from '@/screens/home/scroll-navigation-bar';
import NativeShareLink from '@/specs/NativeShareLink';
import { useEffect, useRef } from 'react';
import { AppState, AppStateStatus, StyleSheet, View } from 'react-native';

const HomeScreen = () => {
  const appState = useRef(AppState.currentState);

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
      <SharedLinkList />
    </View>
  );
};

const styles = StyleSheet.create({
  container: {
    flex: 1,
  },
});

export default HomeScreen;

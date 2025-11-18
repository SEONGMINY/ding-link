import { createContext, ReactNode, useContext, useMemo } from 'react';

import {
  makeMutable,
  SharedValue,
  useSharedValue,
} from 'react-native-reanimated';

type ScrollUpActiveType = {
  isActive: SharedValue<boolean>;
};

const ScrollUpActiveContext = createContext<ScrollUpActiveType>({
  isActive: makeMutable(true),
});

interface ScrollUpActiveProviderProps {
  children?: ReactNode;
}

const ScrollUpActiveProvider = ({ children }: ScrollUpActiveProviderProps) => {
  const isActive = useSharedValue(true);
  const value = useMemo(() => ({ isActive }), [isActive]);

  return (
    <ScrollUpActiveContext.Provider value={value}>
      {children}
    </ScrollUpActiveContext.Provider>
  );
};

const useScrollUpActive = () => {
  return useContext(ScrollUpActiveContext);
};

export { ScrollUpActiveProvider, useScrollUpActive };

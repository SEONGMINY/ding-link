import { TurboModule, TurboModuleRegistry } from 'react-native';

type SharedLink = {
  id: string;
  type: string;
  value: string;
  title?: string;
  folder?: string;
  faviconUrl?: string;
  thumbnailUrl?: string;
  note?: string;
  createdAt: string;
};

export interface Spec extends TurboModule {
  getPendingSharedLinks(): Promise<Array<SharedLink>>;
  clearPendingSharedLinks(): Promise<void>;
}

export default TurboModuleRegistry.getEnforcing<Spec>('NativeShareLink');

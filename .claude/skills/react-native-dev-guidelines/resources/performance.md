# 성능 최적화 패턴

## 리스트 최적화

### FlashList 사용

```typescript
import { FlashList } from '@shopify/flash-list';

function OptimizedList({ data }) {
  return (
    <FlashList
      data={data}
      renderItem={({ item }) => <ListItem item={item} />}
      estimatedItemSize={100}
      keyExtractor={(item) => item.id}
    />
  );
}
```

### FlashList vs FlatList

| 항목 | FlashList | FlatList |
|------|-----------|----------|
| 렌더링 방식 | 재활용 기반 | 윈도우 기반 |
| 메모리 사용 | 낮음 | 높음 |
| 스크롤 성능 | 우수 | 보통 |
| 설정 필요 | estimatedItemSize 필수 | 없음 |

### 필수 최적화

```typescript
// 1. keyExtractor 항상 제공
keyExtractor={(item) => item.id}

// 2. estimatedItemSize 정확하게 설정
estimatedItemSize={120}

// 3. getItemType으로 다른 크기 아이템 구분
getItemType={(item) => (item.type === 'header' ? 'header' : 'row')}
```

## 컴포넌트 최적화

### React.memo 사용

```typescript
import { memo } from 'react';

interface ListItemProps {
  item: ItemType;
  onPress: (id: string) => void;
}

const ListItem = memo(function ListItem({ item, onPress }: ListItemProps) {
  return (
    <Pressable onPress={() => onPress(item.id)}>
      <Text>{item.title}</Text>
    </Pressable>
  );
});
```

### useCallback으로 함수 메모이제이션

```typescript
const handlePress = useCallback((id: string) => {
  // 처리 로직
}, [dependencies]);
```

### useMemo로 값 메모이제이션

```typescript
const processedData = useMemo(() => {
  return data.filter(item => item.isActive).sort((a, b) => a.order - b.order);
}, [data]);
```

## 이미지 최적화

### 빠른 이미지 라이브러리 사용

```typescript
import FastImage from 'react-native-fast-image';

function OptimizedImage({ uri }) {
  return (
    <FastImage
      source={{ uri, priority: FastImage.priority.normal }}
      style={styles.image}
      resizeMode={FastImage.resizeMode.cover}
    />
  );
}
```

### 이미지 캐싱 전략

```typescript
// 우선순위 설정
FastImage.priority.low     // 백그라운드 로딩
FastImage.priority.normal  // 일반
FastImage.priority.high    // 즉시 필요

// 캐시 제어
FastImage.cacheControl.immutable  // 영구 캐시
FastImage.cacheControl.web        // 웹 표준 캐시
FastImage.cacheControl.cacheOnly  // 캐시만 사용
```

## 렌더링 최적화

### 불필요한 렌더링 방지

```typescript
// BAD - 매 렌더링마다 새 객체 생성
<View style={{ padding: 10 }}>

// GOOD - StyleSheet 사용
<View style={styles.container}>

const styles = StyleSheet.create({
  container: { padding: 10 },
});
```

### 조건부 렌더링 최적화

```typescript
// BAD - 항상 컴포넌트 생성
{isVisible && <ExpensiveComponent />}

// GOOD - 필요할 때만 렌더링
{isVisible ? <ExpensiveComponent /> : null}
```

## 네트워크 최적화

### 데이터 페칭 최적화

```typescript
// 페이지네이션 적용
const fetchData = async (page: number) => {
  const response = await api.getData({ page, limit: 20 });
  return response;
};

// 무한 스크롤
<FlashList
  data={data}
  onEndReached={loadMore}
  onEndReachedThreshold={0.5}
/>
```

## 메모리 관리

### 리스너 정리

```typescript
useEffect(() => {
  const subscription = EventEmitter.addListener('event', handler);

  return () => {
    subscription.remove();
  };
}, []);
```

### 애니메이션 정리

```typescript
useEffect(() => {
  const animation = Animated.timing(value, config);
  animation.start();

  return () => {
    animation.stop();
  };
}, []);
```

## 디버깅 도구

### Flipper 사용

- React DevTools
- Network Inspector
- Performance Monitor

### Performance Monitor

```typescript
// 개발 모드에서 활성화
import { PerformanceMonitor } from 'react-native-performance';

PerformanceMonitor.setEnabled(true);
```

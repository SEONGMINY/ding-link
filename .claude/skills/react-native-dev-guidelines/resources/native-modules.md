# Turbo Native Module 가이드 (iOS)

## 개요

Turbo Native Module은 React Native의 새로운 아키텍처에서 네이티브 기능을 JavaScript로 노출하는 방법입니다.

## 디렉토리 구조

```
ios/
├── NativeModuleName/
│   ├── RCTNativeModuleName.h
│   └── RCTNativeModuleName.mm
src/
└── specs/
    └── NativeModuleName.ts
```

## TypeScript Spec 정의

### 기본 구조

```typescript
// src/specs/NativeModuleName.ts
import type { TurboModule } from 'react-native';
import { TurboModuleRegistry } from 'react-native';

export interface Spec extends TurboModule {
  // 동기 함수
  getValue(): string;

  // 비동기 함수
  fetchData(): Promise<DataType>;

  // 콜백 함수
  addListener(eventName: string): void;
  removeListeners(count: number): void;
}

export default TurboModuleRegistry.getEnforcing<Spec>('NativeModuleName');
```

### 타입 정의

```typescript
// 객체 타입
export interface SharedLink {
  url: string;
  title: string | null;
  timestamp: number;
}

export interface Spec extends TurboModule {
  getPendingSharedLinks(): Promise<SharedLink[]>;
}
```

## iOS 네이티브 구현

### 헤더 파일 (.h)

```objc
// ios/NativeModuleName/RCTNativeModuleName.h
#import <React/RCTBridgeModule.h>

@interface RCTNativeModuleName : NSObject <RCTBridgeModule>
@end
```

### 구현 파일 (.mm)

```objc
// ios/NativeModuleName/RCTNativeModuleName.mm
#import "RCTNativeModuleName.h"
#import <React/RCTBridge.h>
#import <React/RCTUtils.h>

// Codegen에서 생성된 헤더 포함
#import <NativeModuleNameSpec/NativeModuleNameSpec.h>

@interface RCTNativeModuleName () <NativeModuleNameSpec>
@end

@implementation RCTNativeModuleName

RCT_EXPORT_MODULE(NativeModuleName)

// 동기 함수 구현
RCT_EXPORT_SYNCHRONOUS_TYPED_METHOD(NSString *, getValue)
{
  return @"value";
}

// 비동기 함수 구현 (Promise)
RCT_EXPORT_METHOD(fetchData:(RCTPromiseResolveBlock)resolve
                  reject:(RCTPromiseRejectBlock)reject)
{
  // 비동기 작업 수행
  dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
    NSDictionary *result = @{@"key": @"value"};
    resolve(result);
  });
}

// Spec 프로토콜 구현
- (std::shared_ptr<facebook::react::TurboModule>)getTurboModule:
    (const facebook::react::ObjCTurboModule::InitParams &)params
{
  return std::make_shared<facebook::react::NativeModuleNameSpecJSI>(params);
}

@end
```

## Codegen 설정

### package.json

```json
{
  "codegenConfig": {
    "name": "NativeModuleNameSpec",
    "type": "modules",
    "jsSrcsDir": "src/specs",
    "android": {
      "javaPackageName": "com.yourapp.nativemodulename"
    }
  }
}
```

## 사용 예시

```typescript
// React Native에서 사용
import NativeModuleName from '@/specs/NativeModuleName';

async function getData() {
  const result = await NativeModuleName.fetchData();
  return result;
}
```

## Share Extension 연동

### Swift 구현 (ShareViewController.swift)

```swift
import UIKit
import Social

class ShareViewController: SLComposeServiceViewController {
  override func didSelectPost() {
    guard let extensionItem = extensionContext?.inputItems.first as? NSExtensionItem,
          let itemProvider = extensionItem.attachments?.first else {
      return
    }

    itemProvider.loadItem(forTypeIdentifier: "public.url") { (url, error) in
      if let shareURL = url as? URL {
        self.saveToAppGroup(url: shareURL)
      }
      self.extensionContext?.completeRequest(returningItems: nil)
    }
  }

  private func saveToAppGroup(url: URL) {
    let userDefaults = UserDefaults(suiteName: "group.com.yourapp")
    var pendingLinks = userDefaults?.array(forKey: "pendingSharedLinks") as? [[String: Any]] ?? []

    pendingLinks.append([
      "url": url.absoluteString,
      "timestamp": Date().timeIntervalSince1970
    ])

    userDefaults?.set(pendingLinks, forKey: "pendingSharedLinks")
  }
}
```

## 주의사항

1. **Codegen 실행**: spec 파일 수정 후 `pod install` 필요
2. **App Group**: Share Extension과 메인 앱 간 데이터 공유 시 App Group 설정 필요
3. **스레드 안전성**: 네이티브 코드에서 적절한 스레드 관리 필요

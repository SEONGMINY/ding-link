# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

This is a React Native 0.82.1 application named "ding" that implements a shared link management system with a grid-based UI and native iOS Share Extension integration.

## Development Commands

### Running the App
- **Start Metro bundler**: `npm start`
- **Run on iOS**: `npm run ios`
  - **Important**: Before first run or after updating native dependencies:
    ```bash
    bundle install
    bundle exec pod install
    ```
- **Run on Android**: `npm run android`

### Code Quality
- **Lint**: `npm run lint`
- **Run tests**: `npm test`

### Requirements
- Node.js >= 20

## Architecture

### Native Integration Layer

The app features a **custom Turbo Native Module** (`NativeShareLink`) that bridges iOS share extension functionality to React Native:

- **Spec Definition**: `src/specs/NativeShareLink.ts` defines the TypeScript interface for the native module
- **iOS Implementation**: `ios/NativeShareLink/RCTNativeShareLink.{h,mm}` implements the native bridge
- **iOS Share Extension**: `ios/ShareIntent/ShareViewController.swift` handles incoming shared links from other apps
- **Codegen Config**: The `codegenConfig` in package.json auto-generates native bindings for the module

### State Management Pattern

The app uses a **shared value-based architecture** with React Native Reanimated v4:

- Shared values (`useSharedValue`) are used for cross-component state coordination
- The `useScrollUpActive` hook (src/screens/home/hooks/use-scroll-up-active.tsx) provides a shared value that coordinates scroll-based UI visibility between components
- Components read from the same shared value instance to maintain synchronized state without prop drilling

### UI Architecture

#### Grid Layout System
The `SharedLinkList` component (src/screens/home/hooks/shared-link-list.tsx) implements a **responsive grid with pinch-to-zoom**:

- Three grid states: SMALL (1 column), MEDIUM (3 columns), LARGE (5 columns)
- Pinch gesture controls grid density with visual feedback using rubber-band clamping
- Uses Reanimated's `LinearTransition` for smooth grid transitions
- Dynamic item sizing calculated based on screen width and grid state

#### Scroll-Based Navigation
The `ScrollNavigationBar` component shows/hides based on scroll direction:

- Appears when scrolling up, hides when scrolling down
- Controlled by the shared `isActive` value from `useScrollUpActive`
- Uses spring animations for smooth transitions

### Module Resolution

The project uses **Babel module resolver** with `@` alias:
- `@/` maps to `./src/`
- Example: `import HomeScreen from '@/screens/home'`

### Animation Stack

The app heavily uses **react-native-reanimated v4** with **react-native-worklets**:
- Worklet functions (marked with `'worklet'`) run on the UI thread
- Animated values use `useSharedValue` for performance
- Gesture handling via `react-native-gesture-handler`

### App Lifecycle

The `HomeScreen` component monitors `AppState` changes:
- When app becomes active (from background/inactive), it fetches pending shared links via `NativeShareLink.getPendingSharedLinks()`
- This enables the share extension workflow where links shared from other apps are queued and retrieved when the app opens

## Code Organization

```
src/
  ├── App.tsx                           # Root component with providers
  ├── constants/                        # Shared constants (colors, etc.)
  ├── screens/
  │   └── home/
  │       ├── index.tsx                 # HomeScreen - main screen with AppState monitoring
  │       ├── scroll-navigation-bar.tsx # Collapsible navigation bar
  │       └── hooks/
  │           ├── shared-link-list.tsx  # Grid list with pinch-to-zoom
  │           └── use-scroll-up-active.tsx # Shared scroll state hook
  ├── specs/                            # Turbo Module specs (codegen)
  └── ui/                               # Reusable UI components
```

## Key Patterns

### When Working with Animations
- **CRITICAL**: Animations must be implemented on the UI thread using Reanimated whenever possible
- Use `'worklet'` directive for functions that need to run on UI thread
- Animated styles must use `useAnimatedStyle` hook
- Shared values coordinate state across components without re-renders
- **IMPORTANT**: If implementation requires JS thread operations in animation logic, do NOT decide arbitrarily - always ask the user first to confirm whether it's acceptable for the specific use case

### When Modifying the Native Module
1. Update TypeScript spec in `src/specs/NativeShareLink.ts`
2. Update native implementation in `ios/NativeShareLink/RCTNativeShareLink.mm`
3. Run `bundle exec pod install` in iOS directory
4. Rebuild the app

### When Adding Share Extension Features
- Share extension logic lives in `ios/ShareIntent/ShareViewController.swift`
- Shared data is retrieved in React Native via `NativeShareLink.getPendingSharedLinks()`
- Data structure defined by `SharedLink` type in `src/specs/NativeShareLink.ts`

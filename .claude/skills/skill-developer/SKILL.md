---
name: skill-developer
description: Claude Code 스킬 생성 및 관리 가이드. 스킬 생성, skill-rules.json 수정, 트리거 패턴, 훅 작업, 스킬 활성화 디버깅, 프로그레시브 디스클로저 구현에 사용합니다.
---

# Skill Developer Guide

## Purpose

Claude Code에서 자동 활성화 시스템을 갖춘 스킬을 생성하고 관리하기 위한 종합 가이드입니다.

## When to Use This Skill

다음을 언급할 때 자동 활성화:
- 스킬 생성 또는 추가
- 스킬 트리거나 규칙 수정
- 스킬 활성화 작동 방식 이해
- 스킬 활성화 이슈 디버깅
- skill-rules.json 작업
- 훅 시스템 메커니즘
- 프로그레시브 디스클로저
- YAML frontmatter
- 500-line 규칙

---

## System Overview

### Two-Hook Architecture

**1. UserPromptSubmit Hook** (능동적 제안)
- **파일**: `.claude/hooks/skill-activation-prompt.ts`
- **트리거**: Claude가 사용자 프롬프트를 보기 전
- **목적**: 키워드 + 의도 패턴 기반으로 관련 스킬 제안
- **사용 사례**: 주제 기반 스킬, 암시적 작업 감지

**2. Stop Hook - Error Handling Reminder** (부드러운 알림)
- **파일**: `.claude/hooks/error-handling-reminder.ts`
- **트리거**: Claude가 응답을 완료한 후
- **목적**: 작성된 코드의 에러 핸들링 자가 평가 알림
- **사용 사례**: 워크플로우를 차단하지 않으면서 에러 핸들링 인식

### Configuration File

**위치**: `.claude/skills/skill-rules.json`

정의 내용:
- 모든 스킬과 트리거 조건
- 적용 레벨 (block, suggest, warn)
- 파일 경로 패턴 (glob)
- 콘텐츠 감지 패턴 (regex)
- 스킵 조건 (세션 추적, 파일 마커, 환경 변수)

---

## Skill Types

### 1. Guardrail Skills

**목적:** 에러를 방지하는 중요한 베스트 프랙티스 적용

**특성:**
- Type: `"guardrail"`
- Enforcement: `"block"`
- Priority: `"critical"` 또는 `"high"`
- 스킬 사용 전까지 파일 편집 차단
- 일반적인 실수 방지
- 세션 인식 (같은 세션에서 반복 알림 방지)

**사용 시점:**
- 런타임 에러를 유발하는 실수
- 데이터 무결성 우려
- 중요한 호환성 이슈

### 2. Domain Skills

**목적:** 특정 영역에 대한 포괄적 가이드 제공

**특성:**
- Type: `"domain"`
- Enforcement: `"suggest"`
- Priority: `"high"` 또는 `"medium"`
- 권장 사항, 필수 아님
- 주제 또는 도메인 특화
- 포괄적인 문서화

**사용 시점:**
- 깊은 지식이 필요한 복잡한 시스템
- 베스트 프랙티스 문서화
- 아키텍처 패턴
- 사용법 가이드

---

## Quick Start: Creating a New Skill

### Step 1: Create Skill File

**위치:** `.claude/skills/{skill-name}/SKILL.md`

**템플릿:**
```markdown
---
name: my-new-skill
description: 이 스킬을 트리거하는 키워드를 포함한 간단한 설명. 주제, 파일 유형, 사용 사례를 명시. 트리거 용어를 명확히 작성.
---

# My New Skill

## Purpose
이 스킬이 도움을 주는 내용

## When to Use
특정 시나리오와 조건

## Key Information
실제 가이드, 문서, 패턴, 예제
```

**베스트 프랙티스:**
- ✅ **Name**: 소문자, 하이픈, 동명사 형태 선호 (verb + -ing)
- ✅ **Description**: 모든 트리거 키워드/구문 포함 (최대 1024자)
- ✅ **Content**: 500줄 미만 - 세부 사항은 참조 파일 사용
- ✅ **Examples**: 실제 코드 예제
- ✅ **Structure**: 명확한 헤딩, 리스트, 코드 블록

### Step 2: Add to skill-rules.json

**기본 템플릿:**
```json
{
  "my-new-skill": {
    "type": "domain",
    "enforcement": "suggest",
    "priority": "medium",
    "promptTriggers": {
      "keywords": ["키워드1", "키워드2"],
      "intentPatterns": ["(만들|추가).*?무언가"]
    }
  }
}
```

### Step 3: Test Triggers

**UserPromptSubmit 테스트:**
```bash
echo '{"session_id":"test","prompt":"테스트 프롬프트"}' | \
  npx tsx .claude/hooks/skill-activation-prompt.ts
```

### Step 4: Refine Patterns

테스트 기반으로:
- 누락된 키워드 추가
- 거짓 양성 줄이기 위해 의도 패턴 개선
- 파일 경로 패턴 조정
- 실제 파일에 대해 콘텐츠 패턴 테스트

### Step 5: Follow Best Practices

✅ SKILL.md 500줄 미만 유지
✅ 참조 파일로 프로그레시브 디스클로저 사용
✅ 100줄 이상 참조 파일에 목차 추가
✅ 트리거 키워드가 포함된 상세한 description 작성
✅ 문서화 전 3개 이상의 실제 시나리오로 테스트
✅ 실제 사용에 기반하여 반복 개선

---

## Enforcement Levels

### BLOCK (Critical Guardrails)

- Edit/Write 도구 실행 물리적 차단
- 훅에서 exit code 2, stderr → Claude
- Claude가 메시지를 보고 진행하려면 스킬 사용 필수
- **용도**: 중요한 실수, 데이터 무결성, 보안 이슈

### SUGGEST (Recommended)

- Claude가 프롬프트를 보기 전 알림 주입
- Claude가 관련 스킬 인식
- 강제가 아닌 권장
- **용도**: 도메인 가이드, 베스트 프랙티스, 사용법 가이드

### WARN (Optional)

- 낮은 우선순위 제안
- 권장만, 최소한의 적용
- **용도**: 있으면 좋은 제안, 정보성 알림

---

## Skip Conditions & User Control

### 1. Session Tracking

**목적:** 같은 세션에서 반복 알림 방지

**작동 방식:**
- 첫 편집 → 훅이 차단, 세션 상태 업데이트
- 두 번째 편집 (같은 세션) → 훅이 허용
- 다른 세션 → 다시 차단

**상태 파일:** `.claude/hooks/state/skills-used-{session_id}.json`

### 2. File Markers

**목적:** 검증된 파일에 대한 영구 스킵

**마커:** `// @skip-validation`

**사용:**
```typescript
// @skip-validation
import { SomeModule } from './some-module';
// 이 파일은 수동으로 검증됨
```

### 3. Environment Variables

**목적:** 긴급 비활성화, 임시 오버라이드

**전역 비활성화:**
```bash
export SKIP_SKILL_GUARDRAILS=true
```

---

## Testing Checklist

새 스킬 생성 시 확인:

- [ ] `.claude/skills/{name}/SKILL.md`에 스킬 파일 생성
- [ ] name과 description이 있는 적절한 frontmatter
- [ ] `skill-rules.json`에 항목 추가
- [ ] 실제 프롬프트로 키워드 테스트
- [ ] 변형으로 의도 패턴 테스트
- [ ] 실제 파일로 파일 경로 패턴 테스트
- [ ] 파일 콘텐츠에 대해 콘텐츠 패턴 테스트
- [ ] (guardrail인 경우) 차단 메시지가 명확하고 실행 가능
- [ ] 스킵 조건 적절히 구성
- [ ] 우선순위 레벨이 중요도와 일치
- [ ] 테스트에서 거짓 양성 없음
- [ ] 테스트에서 거짓 음성 없음
- [ ] JSON 문법 검증: `jq . skill-rules.json`
- [ ] **SKILL.md 500줄 미만** ⭐
- [ ] 필요시 참조 파일 생성
- [ ] 100줄 이상 파일에 목차 추가

---

## Reference Files

특정 주제에 대한 상세 정보는 참조:

### [TRIGGER_TYPES.md](TRIGGER_TYPES.md)
모든 트리거 유형 완전 가이드:
- 키워드 트리거
- 의도 패턴
- 파일 경로 트리거
- 콘텐츠 패턴
- 각각의 베스트 프랙티스와 예제

### [SKILL_RULES_REFERENCE.md](SKILL_RULES_REFERENCE.md)
완전한 skill-rules.json 스키마:
- 전체 TypeScript 인터페이스 정의
- 필드별 설명
- 완전한 guardrail 스킬 예제
- 완전한 domain 스킬 예제

### [HOOK_MECHANISMS.md](HOOK_MECHANISMS.md)
훅 내부 심층 분석:
- UserPromptSubmit 흐름
- PreToolUse 흐름
- Exit code 동작 테이블
- 세션 상태 관리

### [TROUBLESHOOTING.md](TROUBLESHOOTING.md)
종합 디버깅 가이드:
- 스킬이 트리거되지 않음
- PreToolUse가 차단하지 않음
- 거짓 양성 (너무 많은 트리거)
- 훅이 실행되지 않음

### [PATTERNS_LIBRARY.md](PATTERNS_LIBRARY.md)
바로 사용 가능한 패턴 컬렉션:
- 의도 패턴 라이브러리 (regex)
- 파일 경로 패턴 라이브러리 (glob)
- 콘텐츠 패턴 라이브러리 (regex)

---

## Quick Reference Summary

### Create New Skill (5 Steps)

1. `.claude/skills/{name}/SKILL.md` 생성 (frontmatter 포함)
2. `.claude/skills/skill-rules.json`에 항목 추가
3. `npx tsx` 명령으로 테스트
4. 테스트 기반으로 패턴 개선
5. SKILL.md 500줄 미만 유지

### Trigger Types

- **Keywords**: 명시적 주제 언급
- **Intent**: 암시적 행동 감지
- **File Paths**: 위치 기반 활성화
- **Content**: 기술 특화 감지

### Enforcement

- **BLOCK**: Exit code 2, critical만
- **SUGGEST**: 컨텍스트 주입, 가장 일반적
- **WARN**: 권장, 거의 사용 안 함

### Skip Conditions

- **Session tracking**: 자동 (반복 알림 방지)
- **File markers**: `// @skip-validation` (영구 스킵)
- **Env vars**: `SKIP_SKILL_GUARDRAILS` (긴급 비활성화)

### Best Practices

✅ **500-line 규칙**: SKILL.md 500줄 미만 유지
✅ **프로그레시브 디스클로저**: 세부 사항은 참조 파일 사용
✅ **목차**: 100줄 이상 참조 파일에 추가
✅ **한 레벨 깊이**: 참조를 깊게 중첩하지 않음
✅ **풍부한 description**: 모든 트리거 키워드 포함 (최대 1024자)
✅ **먼저 테스트**: 광범위한 문서화 전 3개 이상 평가 구축
✅ **동명사 네이밍**: verb + -ing 선호 (예: "processing-pdfs")

---

## Related Files

**Configuration:**
- `.claude/skills/skill-rules.json` - 마스터 설정
- `.claude/hooks/state/` - 세션 추적
- `.claude/settings.json` - 훅 등록

**Hooks:**
- `.claude/hooks/skill-activation-prompt.ts` - UserPromptSubmit
- `.claude/hooks/error-handling-reminder.ts` - Stop event

**All Skills:**
- `.claude/skills/*/SKILL.md` - 스킬 콘텐츠 파일

---

**Line Count**: < 500 (500-line 규칙 준수) ✅
**Progressive Disclosure**: 상세 정보는 참조 파일 ✅

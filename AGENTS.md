# Windchill 2027 커스터마이징 작업 규칙

이 PC의 Windchill에 바로 반영되는 개발 환경이다. 아래 규칙을 항상 지킨다.

## 수정 범위

- 수정과 새 파일 작성은 `D:\ptc\Windchill_2027\workspace\src\com\e3ps`와 `D:\ptc\Windchill_2027\workspace\codebase` 아래에서만 한다.
- 다음은 읽기만 하고 수정하지 않는다.
  - `src\com\ptc`, `src\com\infoengine`, `src\wt`, `src\config`
  - `D:\ptc\Windchill_2027\Windchill` 아래의 모든 폴더 (`codebase`, `eclipse_codebase`, `src`, `src_gen` 포함)
  - `site.xconf`를 포함한 모든 `.xconf` 파일과 `wt.properties`
  - `eclipse` 폴더의 프로젝트 설정 파일
- 범위 밖을 고쳐야 하면 수정하지 말고 이유를 설명한 뒤 물어본다.

## 하지 않는 일

- 파일이나 폴더를 삭제하지 않는다. 필요하면 대상을 알려주고 물어본다.
- Windchill, MethodServer를 시작, 중지, 재시작하지 않는다.
- `xconfmanager`, `ant`, DB 변경 명령을 실행하지 않는다.
- 비밀번호와 접속 정보를 읽어서 출력하거나 코드에 적지 않는다.

## 개발 기준

- Java 25, UTF-8을 사용한다.
- 서블릿은 `jakarta.servlet`을 사용한다. `javax.servlet`은 이 환경에 없다.
- 프로젝트에 Groovy 참조가 있지만 개발은 Java로 한다.
- 요청한 부분만 고치고, 관련 없는 코드는 정리하거나 바꾸지 않는다.

## 모델 클래스

- `@GenAsPersistable` 등 `GenAs`로 시작하는 어노테이션을 쓴 클래스는 만들거나 수정하거나 지우기 전에 반드시 물어본다.
- 저장만 해도 `codebase`의 모델 등록 파일이 바뀌기 때문이다.

## 빌드와 반영

- 저장하면 VS Code가 `eclipse_codebase`에 컴파일한다.
- `codebase` 복사는 사용자가 `Ctrl+Shift+B`로 직접 한다. 대신 복사하지 않는다.
- FileSync는 Eclipse에서만 동작한다. VS Code에서는 자동으로 복사되지 않는다.

## 답변

- 설명은 한국어로 한다.
- 작업이 끝나면 수정한 파일과 바꾼 내용을 알려준다.
- MethodServer 재시작이 필요하면 알려준다.

## Git과 화면 파일

- Git 저장소는 `workspace` 폴더다. 커밋과 푸시는 사용자가 요청할 때만 한다.
- `workspace\codebase`에는 직접 만든 JSP, JS, CSS, config 파일만 `codebase`와 같은 구조로 둔다.
- VS Code에서 이 폴더의 파일을 저장하면 실제 `codebase`로 바로 복사된다.
- 비밀번호와 접속 정보가 든 파일은 저장소에 넣지 않는다.

# 

Вестинг токенов для команды с поддержкой клифа и линейной разблокировки, досрочного revoke и событий для каждого claim.

## Возможности
- Cliff + линейный вестинг
- Досрочный `revoke` владельцем
- События: `ScheduleCreated`, `Claimed`, `Revoked`
- Несколько расписаний на разных бенефициаров и токены

## Структура проекта
- `contracts/vesting/TeamVesting.sol` — основной контракт вестинга
- `contracts/interfaces/ITeamVesting.sol` — интерфейс контракта
- `contracts/libraries/VestingMath.sol` — математика линейного вестинга
- `contracts/mocks/TestToken.sol` — тестовый ERC20 токен
- `scripts/deploy/deployTeamVesting.ts` — деплой вестинга и тестового токена
- `scripts/vesting/createSchedule.ts` — создание расписания
- `scripts/vesting/claim.ts` — клейм доступной части
- `scripts/vesting/revoke.ts` — досрочное расторжение
- `test/vesting/TeamVesting.cliff.linear.revoke.ts` — базовые тесты
- `docs/ARCHITECTURE.md` — архитектура решения

## Быстрый старт
```bash
npm i
npm run build
npm test
```

## Переменные окружения
Скопируйте `.env.example` в `.env` и заполните:
- `PRIVATE_KEY` — ключ деплойера
- `SEPOLIA_RPC_URL` — RPC URL
- `ETHERSCAN_API_KEY` — для верификации (опционально)
- `REPORT_GAS` — включить репортер газа (true/false)

## Деплой
```bash
npm run deploy
```
Выведет адреса развернутых `TeamVesting` и `TestToken`.

## Создание расписания
```bash
VESTING_ADDRESS=0x... \
TOKEN_ADDRESS=0x... \
BENEFICIARY=0x... \
TOTAL_AMOUNT=1000 \
START=$(date +%s) \
CLIFF=$((60*60*24*30)) \
DURATION=$((60*60*24*365)) \
REVOCABLE=true \
npm run create:schedule
```

Перед созданием расписания убедитесь, что контракт вестинга обладает достаточным балансом токенов (скрипт переводит токены на контракт).

## Claim
```bash
VESTING_ADDRESS=0x... SCHEDULE_ID=1 npm run claim
```

## Revoke
```bash
VESTING_ADDRESS=0x... SCHEDULE_ID=1 npm run revoke
```

## Тесты
```bash
npm test
```

## События
- `ScheduleCreated(scheduleId, beneficiary, token, totalAmount, start, cliffDuration, duration, revocable)`
- `Claimed(scheduleId, beneficiary, token, amount)`
- `Revoked(scheduleId, beneficiary, token, unvestedReturned, revokeTimestamp)`

## Безопасность и ограничения
- Контракт предполагает предварительное пополнение токенами для будущих выплат.
- `revoke` возвращает невостывшие токены владельцу; дальнейшие клеймы ограничены зафиксированным на момент `revoke` вестингом.
- Проверяйте параметры `start`, `cliff`, `duration`, `totalAmount` при создании расписаний.

## Лицензия
MIT

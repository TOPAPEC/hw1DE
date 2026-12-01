# ДЗ-1. Землетрясения из USGS в PostgreSQL

## Источник

Взял открытый REST API USGS Earthquake Catalog. В GeoJSON одного события сразу есть место, время и магнитуда. Хотелось взять небольшую выборку, на которой всё равно можно проверить пагинацию

Запрашиваю землетрясения магнитудой от 5 с 1 января 2024 года 00:00 UTC до 8 января 2024 года 00:00 UTC. В проверенной выборке 33 события, API отдаёт их за четыре запроса (10 + 10 + 10 + 3)

[Запрос первой страницы](https://earthquake.usgs.gov/fdsnws/event/1/query?format=geojson&starttime=2024-01-01&endtime=2024-01-08&minmagnitude=5&eventtype=earthquake&orderby=time-asc&limit=10&offset=1) · [Документация USGS](https://earthquake.usgs.gov/fdsnws/event/1/)

### Какие поля беру

| Поле в `features[]` | Тип в JSON | Что внутри |
|---|---|---|
| `id` | string | Идентификатор события |
| `properties.time` | number | Время в миллисекундах Unix |
| `properties.mag` | number | Магнитуда |
| `properties.place` | string или null | Описание места |
| `geometry.coordinates` | array[number] | Долгота, широта, глубина в км |

Первая запись с нужными полями

```json
{
  "id": "us6000m0xj",
  "properties": {"time": 1704092765477, "mag": 5.8, "place": "42 km NE of Anamizu, Japan"},
  "geometry": {"type": "Point", "coordinates": [137.2491, 37.4933, 10]}
}
```

### Таблица `seismo.events`

| Поле | Тип в PostgreSQL | Что записывается |
|---|---|---|
| `id` | `text`, PK | Идентификатор USGS |
| `ts` | `timestamptz` | Время с указанием UTC |
| `mag` | `double precision` | Магнитуда |
| `place` | `text`, допускает `NULL` | Описание места |
| `lon` | `double precision` | Долгота в градусах |
| `lat` | `double precision` | Широта в градусах |
| `depth_km` | `double precision` | Глубина в километрах |

## Как идут данные

```mermaid
flowchart LR
    A[USGS Earthquake Catalog] --> B[Extract: страницы GeoJSON]
    B --> C[Transform: время UTC и отдельные колонки координат]
    C --> D[Load: PostgreSQL seismo.events]
```

## Запуск

Нужны Docker с Compose и Python 3.11 или 3.12. Git нужен для клонирования репозитория

Если скачали ZIP, распакуйте его и начните с `cd hse-de-hw-1`. При клонировании понадобится HTTPS-адрес репозитория

```bash
read -r -p 'HTTPS-адрес репозитория ' REPO_URL
git clone "$REPO_URL" hse-de-hw-1
cd hse-de-hw-1
cp .env.example .env
```

В `.env` задайте `POSTGRES_PASSWORD`, затем поднимите базу

```bash
docker compose up -d --wait
python -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements.txt
jupyter lab
```

В PowerShell вместо `cp` можно использовать `Copy-Item`, а виртуальное окружение активировать командой `.\.venv\Scripts\Activate.ps1`

Откройте `notebooks/etl.ipynb` и выполните `Run → Run All Cells`. Последняя ячейка выводит `COUNT(*)` и первые пять событий по времени. При повторном запуске счётчик остаётся прежним из-за первичного ключа и `ON CONFLICT DO NOTHING`

Тот же запрос можно выполнить из терминала

```bash
docker compose exec db sh -c 'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -c "SELECT COUNT(*) FROM seismo.events;"'
```

## Результат

На Vast.ai первый запуск добавил 33 строки. Второй добавил 0. После обоих запусков `COUNT(*)` и `COUNT(DISTINCT id)` вернули 33

![Вывод последней ячейки после первого запуска](result.png)

## Что можно улучшить

Добавить повтор запроса с задержкой при временной ошибке USGS. Если запускать загрузку регулярно, обновлять магнитуду и описание места при пересмотре данных по уже загруженному событию

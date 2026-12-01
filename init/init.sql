CREATE SCHEMA IF NOT EXISTS seismo;

CREATE TABLE IF NOT EXISTS seismo.events (
    id text PRIMARY KEY,
    ts timestamptz NOT NULL,
    mag double precision NOT NULL,
    place text,
    lon double precision NOT NULL,
    lat double precision NOT NULL,
    depth_km double precision NOT NULL
);

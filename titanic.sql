-- Titanic API Database Schema
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

CREATE TABLE IF NOT EXISTS people (
  uuid UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  survived INT NOT NULL,
  "passengerClass" INT NOT NULL,
  name VARCHAR(255) NOT NULL,
  sex VARCHAR(255) NOT NULL,
  age REAL NOT NULL,
  "siblingsOrSpousesAboard" INT NOT NULL,
  "parentsOrChildrenAboard" INT NOT NULL,
  fare REAL NOT NULL
);

-- Index for common queries
CREATE INDEX IF NOT EXISTS idx_people_survived ON people(survived);
CREATE INDEX IF NOT EXISTS idx_people_class ON people("passengerClass");
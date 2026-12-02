import "reflect-metadata";
import "dotenv/config";
import "./postgres-compat";
import { DataSource } from "typeorm";

export default new DataSource({
  type: "postgres",
  url: process.env.DATABASE_URL,
  ssl: { rejectUnauthorized: true },
  extra: { max: Number(process.env.DB_POOL_SIZE || 5), options: "-c timezone=UTC" },
  synchronize: false,
});

import { DataSource } from "typeorm";
import { GraduationActor } from "../domain/graduation";
import { MysqlGraduationRepository } from "./graduation.repository";

describe("MysqlGraduationRepository", () => {
  it("orders distinct education levels by selected columns for PostgreSQL", async () => {
    const manager = { query: jest.fn().mockResolvedValue([]) };
    const db = {
      transaction: jest.fn(
        async (
          _isolation: string,
          callback: (transactionManager: typeof manager) => Promise<unknown>,
        ) => callback(manager),
      ),
    } as unknown as DataSource;
    const repository = new MysqlGraduationRepository(db);
    const actor: GraduationActor = {
      id: "1",
      username: "admin",
      permissions: [],
      ip: "",
    };

    await repository.options(actor);

    expect(manager.query.mock.calls[0][0]).toContain("ORDER BY name, id");
    expect(manager.query.mock.calls[0][0]).not.toContain("ORDER BY l.id");
  });
});

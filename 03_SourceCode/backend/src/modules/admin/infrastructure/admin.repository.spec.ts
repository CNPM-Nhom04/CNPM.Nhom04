import { DataSource } from "typeorm";
import { MysqlAdminRepository } from "./admin.repository";

describe("MysqlAdminRepository", () => {
  it("orders user roles with PostgreSQL-compatible CASE expressions", async () => {
    const query = jest
      .fn()
      .mockResolvedValueOnce([])
      .mockResolvedValueOnce([{ total: "0" }]);
    const repository = new MysqlAdminRepository({
      query,
    } as unknown as DataSource);

    await repository.listUsers({ page: 1, limit: 20 });

    const [sql] = query.mock.calls[0];
    expect(sql).toContain("ORDER BY CASE r.role_code");
    expect(sql).toContain("WHEN 'TRAINING_OFFICER' THEN 2");
    expect(sql).not.toContain("FIELD(");
  });

  it("maps the database role without treating a missing role as a student", async () => {
    const query = jest
      .fn()
      .mockResolvedValueOnce([
        {
          id: "1",
          username: "lecturer",
          hoTen: "Giảng viên",
          email: "lecturer@example.edu",
          donViId: "2",
          donVi: "Khoa",
          accountStatus: "ACTIVE",
          scopeSummary: null,
          role_code: "LECTURER",
        },
        {
          id: "2",
          username: "unassigned",
          hoTen: "Chưa gán",
          email: "unassigned@example.edu",
          donViId: null,
          donVi: "",
          accountStatus: "ACTIVE",
          scopeSummary: null,
          role_code: null,
        },
      ])
      .mockResolvedValueOnce([{ total: "2" }]);
    const repository = new MysqlAdminRepository({
      query,
    } as unknown as DataSource);

    const result = await repository.listUsers({ page: 1, limit: 20 });

    expect(result.data.map((user) => user.vaiTro)).toEqual([
      "GIANG_VIEN",
      null,
    ]);
    expect(query.mock.calls[0][0]).toContain("AS role_code");
  });
});

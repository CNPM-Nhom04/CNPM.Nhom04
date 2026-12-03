import { DataSource } from "typeorm";
import { MysqlReportRepository } from "./report.repository";
import { AdminReportExport1794200000000 } from "../../../core/database/migrations/1794200000000-AdminReportExport";
describe("Reports after AGU catalog import", () => {
  it("uses active source catalog with real credit metadata and preserves local scope checks", async () => {
    const query = jest.fn().mockResolvedValue([
      {
        id: 1,
        programVersionId: 3,
        status: "DRAFT",
        isSourceVersion: 1,
        tongTinChi: null,
        soHocVien: 0,
      },
    ]);
    const repo = new MysqlReportRepository({ query } as unknown as DataSource);
    const rows = await repo.findAll(
      { actorId: "1", selectedDegree: "MASTER" },
      0,
      20,
    );
    expect(rows[0]).toMatchObject({
      tongTinChi: null,
      trangThai: "Công bố trên AGU",
    });
    const [sql, params] = query.mock.calls[0];
    expect(sql).toContain("p.deleted_at IS NULL");
    expect(sql).toContain("program_version_sources");
    expect(sql).toContain("src.total_credits");
    expect(sql).toContain("user_scopes");
    expect(sql).toContain("vw_user_student_access");
    expect(sql.match(/CAST\(\? AS BIGINT\) IS NULL/g)).toHaveLength(2);
    expect(params.slice(0, 2)).toEqual(["1", "1"]);
    expect(params.slice(-2)).toEqual([20, 0]);
  });

  it("counts active courses across the bank and includes the active term", async () => {
    const query = jest.fn().mockResolvedValue([
      {
        tongChuongTrinh: "2",
        tongHocVien: "5",
        tongHocPhan: "8",
        tyLeHoanThanh: "50",
        hocKyHienHanh: "1 / 2026-2027",
      },
    ]);
    const repo = new MysqlReportRepository({ query } as unknown as DataSource);

    await expect(repo.getSummary({ actorId: "1" })).resolves.toEqual({
      tongChuongTrinh: 2,
      tongHocVien: 5,
      tongHocPhan: 8,
      tyLeHoanThanh: 50,
      hocKyHienHanh: "1 / 2026-2027",
    });

    const [sql, params] = query.mock.calls[0];
    expect(sql).toContain(
      '(SELECT COUNT(*) FROM courses c WHERE c.status = \'ACTIVE\') AS "tongHocPhan"',
    );
    expect(sql).not.toContain("vw_user_course_access");
    expect(sql.match(/CAST\(\? AS BIGINT\) IS NULL/g)).toHaveLength(2);
    expect(sql).toContain('AS "hocKyHienHanh"');
    expect(params.slice(0, 2)).toEqual(["1", "1"]);
  });

  it("only adds the missing export grant to ADMIN", async () => {
    const query = jest.fn();
    await new AdminReportExport1794200000000().up({ query } as any);
    expect(query.mock.calls[0][0]).toContain("r.role_code='ADMIN'");
    expect(query.mock.calls[0][0]).toContain(
      "p.permission_code='PROGRAM_EXPORT'",
    );
    expect(query.mock.calls[0][0]).not.toContain("LECTURER");
  });
});

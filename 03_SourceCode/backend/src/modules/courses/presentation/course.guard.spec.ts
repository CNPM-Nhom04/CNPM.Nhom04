import {
  ExecutionContext,
  ForbiddenException,
} from "@nestjs/common";
import { Reflector } from "@nestjs/core";
import { DataSource } from "typeorm";
import { CourseGuard } from "./course.guard";

describe("CourseGuard", () => {
  const query = jest.fn();
  const request: any = { user: { userId: "12" }, ip: "127.0.0.1" };
  const guard = new CourseGuard(
    { query } as unknown as DataSource,
    { get: jest.fn().mockReturnValue(false) } as unknown as Reflector,
  );
  const context = {
    switchToHttp: () => ({ getRequest: () => request }),
    getHandler: () => function handler() {},
  } as unknown as ExecutionContext;

  it("uses PostgreSQL's lowercase permission alias", async () => {
    query.mockResolvedValue([
      {
        username: "admin",
        account_status: "ACTIVE",
        deleted_at: null,
        permission_codes: "CATALOG_READ,CATALOG_MANAGE",
      },
    ]);

    await expect(guard.canActivate(context)).resolves.toBe(true);
    expect(request.courseActor).toEqual(
      expect.objectContaining({ canManage: true, username: "admin" }),
    );
    expect(query.mock.calls[0][0]).toContain("AS permission_codes");
  });

  it("rejects accounts without catalog read permission", async () => {
    query.mockResolvedValue([
      {
        username: "student",
        account_status: "ACTIVE",
        deleted_at: null,
        permission_codes: "PROGRAM_READ",
      },
    ]);
    await expect(guard.canActivate(context)).rejects.toBeInstanceOf(
      ForbiddenException,
    );
  });
});

import "./core/database/postgres-compat";
import { ExcelRecordsModule } from "./modules/excel-records/excel-records.module";
import { ExcelFormsModule } from "./modules/excel-forms/excel-forms.module";
import { StudentAccountsModule } from "./modules/student-accounts/student-accounts.module";
import { StudentProgramModule } from "./modules/student-program/student-program.module";
import { PublicPortalModule } from "./modules/public-portal/public-portal.module";
import { GraduationModule } from "./modules/graduation/graduation.module";
import { ApprovalModule } from "./modules/approvals/approval.module";
import { ComparisonModule } from "./modules/comparisons/comparison.module";
import { Module } from "@nestjs/common";
import { TypeOrmModule } from "@nestjs/typeorm";
import { ConfigModule, ConfigService } from "@nestjs/config";
import { IdentityModule } from "./modules/identity/identity.module";
import { ReportsModule } from "./modules/reports/reports.module";
import { ThesisDefenseModule } from "./modules/thesis-defense/thesis-defense.module";
import { ProgramModule } from "./modules/programs/program.module";
import { ThesisTopicModule } from "./modules/thesis-topic/thesis-topic.module";
import { GradeModule } from "./modules/grades/grade.module";
import { CourseModule } from "./modules/courses/course.module";
import { AdminModule } from "./modules/admin/admin.module";

@Module({
  imports: [
    ConfigModule.forRoot({ isGlobal: true }),
    PublicPortalModule,
    StudentProgramModule,
    StudentAccountsModule,
    TypeOrmModule.forRootAsync({
      imports: [ConfigModule],
      inject: [ConfigService],
      useFactory: (configService: ConfigService) => {
        const ca = configService.get<string>("DATABASE_SSL_CA")?.replace(/\\n/g, "\n");
        return {
          type: "postgres",
          url: configService.getOrThrow<string>("DATABASE_URL"),
          // Supabase's sslmode=require encrypts traffic without validating the CA.
          // Set DATABASE_SSL_CA to the Supabase root certificate to validate the server too.
          ssl: ca ? { ca, rejectUnauthorized: true } : { rejectUnauthorized: false },
          extra: { max: Number(configService.get<string>("DB_POOL_SIZE") || 5), options: "-c timezone=UTC" },
          autoLoadEntities: true,
          synchronize: false,
        };
      },
    }),
    IdentityModule,
    ExcelFormsModule,
    ExcelRecordsModule,
    ReportsModule,
    AdminModule,
    ProgramModule,
    ThesisDefenseModule,
    CourseModule,
    GradeModule,
    ThesisTopicModule,
    ComparisonModule,
    ApprovalModule,
    GraduationModule,
  ],
  controllers: [],
  providers: [],
})
export class AppModule {}

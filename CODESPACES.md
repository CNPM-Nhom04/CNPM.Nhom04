# Chạy dự án bằng GitHub Codespaces và Supabase

Tài liệu này dành cho người mới chạy dự án lần đầu.

## Dự án dùng những database nào?

- **Supabase PostgreSQL** là database chính khi ứng dụng chạy.
- **MariaDB trong Codespaces** chỉ là database tạm để đọc file dữ liệu mẫu `03_SourceCode/backend/src/core/database/ctdt.sql`.
- NestJS (backend) và Next.js (frontend) kết nối với Supabase bằng biến môi trường `DATABASE_URL`.
- Không dùng MariaDB làm database chạy ứng dụng. Không đưa mật khẩu database, Supabase `service_role` key hoặc `DATABASE_URL` vào Git.

Sau khi hoàn tất setup, Codespaces sẽ chạy hai máy chủ:

| Thành phần | Cổng mặc định |
| --- | --- |
| Next.js frontend | `3000` |
| NestJS backend/API | `3002` |

## Yêu cầu trước khi bắt đầu

Người chạy dự án cần có:

1. Một tài khoản GitHub có quyền tạo Codespace.
2. Một tài khoản Supabase.
3. Quyền truy cập repository trên GitHub.

Không cần cài Node.js, MariaDB, PostgreSQL hoặc pgloader trực tiếp trên máy cá nhân; Codespaces sẽ cài đặt môi trường phát triển.

## Bước 1: Tạo project Supabase mới

Với dự án mẫu, nên tạo một Supabase project trống vì quá trình nhập dữ liệu không được phép xóa hoặc thay dữ liệu có sẵn.

1. Đăng nhập Supabase.
2. Chọn **New project**.
3. Ghi lại mật khẩu database (database password), vì mật khẩu này cần đưa vào connection URI.

Lưu ý:

- Không dùng Supabase `anon` key hoặc `service_role` key thay cho `DATABASE_URL`.
- Nếu quên hoặc muốn đổi mật khẩu database, có thể đặt lại trong phần cấu hình database của Supabase.

## Bước 2: Lấy PostgreSQL connection URI

Trong Supabase project:

1. Mở **Connect**.
2. Chọn phương thức kết nối PostgreSQL.
3. Chọn **Session pooler**.
4. Sao chép URI dạng:

```text
postgresql://postgres.[PROJECT_REF]:[URL_ENCODED_PASSWORD]@[POOLER_HOST]:5432/postgres
```

URI phải chứa database password. Nếu password có ký tự đặc biệt như `@`, `#`, `/`, `?` hoặc `:`, hãy mã hóa URI (URL-encode) trước khi ghép vào connection string.

Session pooler được khuyến nghị cho Codespaces vì môi trường này có thể chỉ hỗ trợ IPv4.

## Bước 3: Thêm DATABASE_URL vào Codespaces

1. Mở repository trên GitHub.
2. Vào **Settings** của tài khoản GitHub.
3. Vào **Codespaces**.
4. Tìm mục **Codespaces secrets**.
5. Tạo secret có tên chính xác:

```text
DATABASE_URL
```

6. Dán đầy đủ PostgreSQL Session pooler URI vừa sao chép.

Không chỉnh URI trong Git hoặc thêm mật khẩu vào file `.env.example`.

Secret tùy chọn để xác thực chứng thư TLS đầy đủ:

```text
DATABASE_SSL_CA
```

Nếu cần, tải database root CA certificate trong Supabase tại **Database Settings → SSL Configuration**, sau đó tạo secret `DATABASE_SSL_CA` với nội dung PEM certificate. Không cần secret này để chạy trong môi trường thử nghiệm; nếu thiếu, ứng dụng vẫn dùng TLS ở chế độ `sslmode=require`.

## Bước 4: Tạo Codespace

Sau khi tạo secret:

1. Mở repository.
2. Chọn nút **Code**.
3. Chọn thẻ **Codespaces**.
4. Chọn **Create codespace on** rồi chọn nhánh hiện tại.

Trong lần khởi tạo đầu tiên, Codespaces sẽ tự:

- Cài pgloader và PostgreSQL client.
- Cài dependencies của backend và frontend.
- Khởi động MariaDB tạm.
- Nạp `ctdt.sql` vào MariaDB nếu database chưa có dữ liệu.
- Tạo hoặc cập nhật các file backend/frontend `.env` bị Git ignore.
- Cấp origin cho frontend cổng `3000`.

Nếu thêm, sửa hoặc xóa Codespaces secret sau khi Codespace đã được tạo, hãy chạy lại **Restart Codespace** để script cấu hình cập nhật các file `.env`.

## Tạo file `.env`

Codespaces sẽ tự tạo các file `.env` bị Git ignore khi khởi động:

```text
03_SourceCode/backend/.env
03_SourceCode/frontend/.env
03_SourceCode/frontend/.env.local
```

Các file này chứa cấu hình môi trường cục bộ và không được commit lên Git.

Nếu Codespaces không tạo file hoặc cần cấu hình lại thủ công, tạo backend `.env` bằng `03_SourceCode/backend/.env.example`:

```bash
cd /workspaces/CNPM.Nhom04
cp 03_SourceCode/backend/.env.example 03_SourceCode/backend/.env
```

Sau đó mở `03_SourceCode/backend/.env` và điền giá trị thực:

```dotenv
DATABASE_URL="postgresql://postgres.PROJECT_REF:URL_ENCODED_PASSWORD@POOLER_HOST:5432/postgres?sslmode=require"
DB_POOL_SIZE=5
PORT=3002
JWT_SECRET=tao-mot-chuoi-bao-mat-rieng
FRONTEND_URL=http://localhost:3000
```

Trong Codespaces, cấu hình MariaDB tạm được cung cấp tự động bởi Docker Compose. Không thay đổi các giá trị này trừ khi đã hiểu rõ mục đích import dữ liệu mẫu.

Tạo frontend `.env` từ file mẫu nếu chưa có:

```bash
cp 03_SourceCode/frontend/.env.example 03_SourceCode/frontend/.env.local
```

Nội dung tối thiểu cho frontend trong Codespaces:

```dotenv
DATABASE_URL="postgresql://postgres.PROJECT_REF:URL_ENCODED_PASSWORD@POOLER_HOST:5432/postgres?sslmode=require"
BACKEND_API_URL=http://127.0.0.1:3002
TRUSTED_ORIGINS=https://TEN-CODESPACE-3000.app.github.dev,http://localhost:3000
```

Khi chạy local ngoài Codespaces, có thể bỏ `TRUSTED_ORIGINS` và dùng:

```dotenv
DATABASE_URL="postgresql://postgres.PROJECT_REF:URL_ENCODED_PASSWORD@POOLER_HOST:5432/postgres?sslmode=require"
BACKEND_API_URL=http://127.0.0.1:3002
```

Không đặt `DATABASE_SSL_CA`, `DATABASE_URL`, mật khẩu database hoặc `JWT_SECRET` vào Git. Sau khi chỉnh file `.env`, restart backend và frontend trước khi chạy lại.

## Bước 5: Kiểm tra cấu hình database

Mở terminal trong Codespace rồi chạy:

```bash
cd 03_SourceCode/backend
npx nest build
```

Nếu build thành công, môi trường TypeScript và dependencies cơ bản đã sẵn sàng.

Kiểm tra biến secret đã được nạp bằng cách xem tên biến mà không in mật khẩu:

```bash
test -n "${DATABASE_URL:-}" && echo "DATABASE_URL da san sang" || echo "Chua co DATABASE_URL"
test -n "${DATABASE_SSL_CA:-}" && echo "DATABASE_SSL_CA da san sang" || echo "Khong dung custom CA"
```

## Bước 6: Kiểm tra kết nối Supabase

Từ thư mục gốc của repository:

```bash
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -c "select current_database(), current_user;"
```

Kết quả cần hiện tên database và người dùng PostgreSQL. Nếu lỗi kết nối, xem lại connection URI, mật khẩu database và password đã URL-encode hay chưa.

## Bước 7: Nhập dữ liệu mẫu vào Supabase

Chỉ chạy bước này khi Supabase project/database vẫn trống.

```bash
cd 03_SourceCode/backend
npm run db:import:supabase-sample
```

Quy trình thực hiện:

1. Đọc dữ liệu mẫu từ MariaDB tạm.
2. Dùng pgloader sao dữ liệu sang PostgreSQL.
3. Chạy migration PostgreSQL để tạo khóa, index, ràng buộc, function, view và trigger.

Lệnh trên sẽ dừng lại nếu pgloader gặp lỗi. Chạy lại toàn bộ importer chỉ khi migration chưa được chạy trên một database trống.

Không chạy importer trên project Supabase đang chứa dữ liệu quan trọng.

### Nếu pgloader đã sao dữ liệu nhưng migration chưa hoàn tất

Không chạy lại `npm run db:import:supabase-sample` vì có thể tạo bản ghi trùng.

Sau khi cập nhật repository và đã vào thư mục backend, áp dụng migration còn thiếu bằng lệnh:

```bash
cd 03_SourceCode/backend
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 \
  -f ../../supabase/migrations/20261202000000_mysql_objects.sql
```

Chỉ dùng cách này để hoàn tất một lần import bị gián đoạn. Không dùng nó thay cho importer đối với database mới.

## Bước 8: Chạy backend

Mở terminal thứ nhất:

```bash
cd 03_SourceCode/backend
npm run start:dev
```

Backend mặc định chạy tại cổng `3002`.

## Bước 9: Chạy frontend

Mở terminal thứ hai:

```bash
cd 03_SourceCode/frontend
npm run dev -- --hostname 0.0.0.0
```

Frontend chạy tại cổng `3000`.

Sau đó mở tab **Ports** trong Codespaces, tìm cổng `3000`, chọn **Open in Browser**. Nếu truy cập `localhost:3000` trong giao diện port forwarding, Codespaces đã cho phép origin này mặc định.

Trong tab **Ports**, có thể đặt mức truy cập:

- **Private** để chỉ tài khoản GitHub được cấp quyền truy cập.
- **Organization** hoặc chế độ công khai chỉ khi nhóm chủ động chấp nhận rủi ro chia sẻ demo.

Đừng đặt mức truy cập công khai nếu chưa kiểm tra dữ liệu và cấu hình bảo mật.

## Cấu hình origin cho frontend

Codespaces tự tạo origin dạng:

```text
https://[TEN-CODESPACE]-3000.app.github.dev
```

Nếu cần thêm origin thủ công, tạo Codespaces secret:

```text
TRUSTED_ORIGINS
```

Giá trị là danh sách origin chính xác, phân cách bằng dấu phẩy, ví dụ:

```text
https://ten-ctdt-3000.app.github.dev,http://localhost:3000
```

Không dùng ký tự wildcard như `*`.

Sau khi thay đổi `TRUSTED_ORIGINS`, khởi động lại Codespace và restart frontend.

## Dữ liệu và JWT secret

Biến `JWT_SECRET` dùng để ký token đăng nhập của ứng dụng.

- Giá trị trong `.devcontainer/compose.yaml` chỉ dành cho Codespaces phát triển.
- Trước khi triển khai thật, tạo một chuỗi bí mật riêng và đặt nó trên máy chủ production.
- Không commit `JWT_SECRET`, database password hoặc Supabase API key bí mật.

## Git trong Codespaces

Codespaces gắn trực tiếp với repository GitHub. Có thể tạo nhánh, commit và push như khi làm việc trên máy cá nhân:

```bash
git status
git switch -c ten-nhanh-moi
git add .
git commit -m "Mo ta thay doi"
git push -u origin ten-nhanh-moi
```

Sau khi push nhánh hoặc pull request, mời người hướng dẫn qua **Settings → Collaborators → Add people** nếu repository được quyền quản lý.

## Các lỗi thường gặp

### `DATABASE_URL is not set`

- Kiểm tra secret trên GitHub có tên chính xác `DATABASE_URL`.
- Restart lại Codespace sau khi tạo hoặc sửa secret.
- Chạy lại lệnh kiểm tra `test -n "${DATABASE_URL:-}"`.

### Kết nối PostgreSQL bị từ chối

- Kiểm tra đã chọn **Session pooler**, không phải Direct connection.
- Kiểm tra password trong URI đã được URL-encode.
- Kiểm tra Supabase project vẫn hoạt động.
- Thử kết nối bằng `psql`.

### pgloader báo lỗi database

- Đảm bảo Supabase database thực sự trống trước lần import đầu.
- Đọc toàn bộ dòng lỗi trong terminal.
- Không chạy lại importer nếu đã thấy dữ liệu copy sang PostgreSQL.
- Áp dụng migration thiếu bằng lệnh `psql` ở Bước 7.

### Frontend không nhận origin mới

- Kiểm tra `TRUSTED_ORIGINS` hoặc origin Codespaces.
- Restart Codespace.
- Dừng và chạy lại `npm run dev -- --hostname 0.0.0.0`.

### Frontend không gọi được backend

- Kiểm tra backend đang chạy ở cổng `3002`.
- Kiểm tra cả hai tiến trình đều được chấp nhận trong tab **Ports**.
- Khởi động lại backend nếu file `.env` của backend thay đổi.

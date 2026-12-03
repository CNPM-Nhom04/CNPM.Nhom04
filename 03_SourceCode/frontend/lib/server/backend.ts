export const AUTH_COOKIE = "ctdt_access_token";

export function backendUrl(path: string) {
  const base = (process.env.BACKEND_API_URL || "http://127.0.0.1:3002").replace(
    /\/$/,
    "",
  );
  return `${base}${path}`;
}

export function upstreamError(status: number) {
  if (status === 401)
    return "Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.";
  if (status === 403) return "Bạn không có quyền sử dụng chức năng này.";
  if (status === 404) return "Không tìm thấy chức năng.";
  if (status === 400) return "Thông tin gửi lên không hợp lệ.";
  if (status === 429) return "Có quá nhiều yêu cầu. Vui lòng thử lại sau.";
  if (status >= 500 && status !== 502)
    return "Backend gặp lỗi khi xử lý dữ liệu. Vui lòng thử lại sau.";
  if (status === 502)
    return "Không thể kết nối dịch vụ backend. Vui lòng thử lại.";
  return "Không thể kết nối dịch vụ. Vui lòng thử lại.";
}
 

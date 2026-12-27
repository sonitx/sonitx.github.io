---
layout: post
title: "Bản Tin Solution Architect ngày 26/12/2026: Debezium, Postgres, AI agent"
date: 2026-12-26 08:00:00 +0700
categories: ["Database", "Hệ phân tán", "AI system"]
description: "Bản tin cho Solution Architect 26/12: lỗi mất dữ liệu trong Debezium, đúng đắn phần mềm, Postgres HA tiết kiệm, suy luận LLM và sandbox cho AI agent."
highlights:
  - "Pipeline CDC cần job đối soát định kỳ: một công cụ kiểm chứng báo 19 bug mất dữ liệu âm thầm trong Debezium."
  - "Với Postgres, hãy tách yêu cầu về độ bền dữ liệu (RPO) khỏi khả năng sẵn sàng (RTO) trước khi chọn số bản sao."
  - "Coi AI agent như mã không đáng tin: đặt credential, chính sách và log ngoài tầm với của nó."
---

Chủ đề hôm nay là **độ tin cậy**: từ pipeline dữ liệu, phần mềm hệ thống, cơ sở dữ liệu cho đến hạ tầng AI. Bạn sẽ thấy một công cụ tìm ra nhiều lỗi mất dữ liệu âm thầm trong Debezium, một kỹ sư AWS nhìn lại những gì kiểm chứng hình thức đã bỏ sót, cách giữ Postgres không mất dữ liệu mà không cần ba máy chủ đầy đủ, kiến trúc suy luận LLM của Cloudflare và cách Netflix cách ly AI agent. Vì đây là bản tổng hợp bù, một số bài đăng từ đầu và giữa tháng 12. Cuối bài có 5 repo GitHub nổi bật trong tuần.

## 1. Lỗi mất dữ liệu âm thầm trong Debezium (20/12)

Jack Vanlightly [chạy Specular](https://jack-vanlightly.com/blog/2026/12/20/what-i-found-running-specular-on-debezium) khoảng 8 giờ trên phần core, connector PostgreSQL, MySQL và các adapter Kafka của Debezium. Công cụ báo 82 bug tái hiện được, nhóm lớn nhất là 19 bug mất dữ liệu âm thầm. Ví dụ, một điều kiện bị đảo khiến snapshot PostgreSQL tụt xuống READ COMMITTED; snapshot tăng dần trên bảng không có khoá chính làm mất gần hết số dòng trong mỗi chunk. Các phát hiện còn chờ maintainer xác minh.

**Lời khuyên cho architect:** Offset tiến lên không có nghĩa là dữ liệu đã đến đích. Với mỗi pipeline CDC quan trọng, hãy có job đối soát định kỳ so sánh số dòng và checksum giữa nguồn và đích, kèm cách chạy lại snapshot khi lệch. Rà soát các bảng không có khoá chính, vì đó là nơi nhiều giả định bị phá vỡ. Trong kiểm thử, đừng dựng lại môi trường sạch sau mỗi lần chạy: hãy giữ replication slot cũ, khởi động lại connector giữa chừng và cho consumer lỗi rồi retry.

## 2. Kiểm chứng kỹ vẫn còn bug: bài học từ Marc Brooker (08/12)

Sau khi dùng chứng minh, model checking và nhiều kỹ thuật kiểm thử cho một thư viện distributed lock, Marc Brooker [vẫn đóng 37 issue](https://brooker.co.za/blog/2026/12/08/incorrectness.html), ít nhất 35 là bug thật. Chỉ 1 bug vi phạm an toàn: tiến trình fork ra nhận trùng ID chủ sở hữu, do đặc tả không tính đến fork. Phần lớn lỗi còn lại liên quan đến liveness, timeout và lớp tích hợp với dịch vụ, hệ điều hành.

**Lời khuyên cho architect:** Kiểm chứng hình thức chỉ tốt bằng đặc tả của nó. Khi thiết kế giao thức như lock, lease hay bầu leader, hãy viết rõ giả định về tiến trình, đồng hồ, bộ sinh số ngẫu nhiên và mạng, rồi hỏi điều gì xảy ra khi từng giả định sai. Đừng chỉ kiểm tra tính an toàn; hãy đặt yêu cầu đo được cho liveness, ví dụ thời gian tối đa để một node khác tiếp quản. Mọi lời gọi từ xa cần có timeout, và nên bơm lỗi, độ trễ, đảo thứ tự ngay trong kiểm thử.

## 3. Postgres không mất dữ liệu mà không cần ba máy đầy đủ (09/12)

ClickHouse [giới thiệu WalListener](https://clickhouse.com/blog/why-postgres-synchronous-replication-doesnt-have-to-cost-3x), một container nhỏ nhận WAL, fsync rồi mới xác nhận commit, thay cho standby thứ hai. Khi standby mất kết nối, WalListener là bản sao bền duy nhất. Tính năng đang ở public beta, chỉ chạy trên NVMe cục bộ, và chính tác giả vẫn khuyên dùng hai standby cho tải quan trọng.

**Lời khuyên cho architect:** Hãy tách hai yêu cầu thường bị gộp làm một: **độ bền dữ liệu** (RPO) và **khả năng sẵn sàng** (RTO). Bộ nhận WAL giải quyết vế đầu với chi phí thấp, nhưng không thay được một standby nóng khi sự cố kéo dài. Trước khi chọn, hãy ghi rõ mức mất dữ liệu và thời gian gián đoạn mà nghiệp vụ chấp nhận, rồi so chi phí từng phương án. Đừng quên diễn tập trường hợp xấu: standby tụt lại đúng lúc primary chết.

## 4. Cloudflare mở mã nguồn Infire, engine suy luận viết bằng Rust (11/12)

[Infire](https://blog.cloudflare.com/open-sourcing-infire) tách prefill và decode thành các server riêng, chuyển KV cache giữa chúng qua RDMA. Cloudflare cho biết p90 thời gian mỗi token trong production giảm khoảng 3 lần sau khi tách. KV cache cũng rất lớn: với một mô hình họ đo, khoảng 4,5 GB ở prompt 8 nghìn token và 144 GB ở 256 nghìn token.

**Lời khuyên cho architect:** Đừng tính dung lượng cho LLM chỉ bằng số request mỗi giây. Prefill và decode gây tải khác nhau, nên hãy thu thập phân bố độ dài prompt, độ dài câu trả lời và mức đồng thời thực tế. Tách hai giai đoạn chỉ đáng làm khi lưu lượng đủ lớn và mạng nội bộ đủ nhanh để chuyển cache. Với đội nhỏ, giới hạn độ dài ngữ cảnh và tận dụng cache thường dễ làm hơn. Nếu tự triển khai, chú ý đặt các server trong mạng riêng.

## 5. Netflix cách ly và kiểm soát AI agent (14/12)

Netflix [chạy agent trong sandbox](https://netflixtechblog.com/isolating-observing-and-controlling-ai-agents-c8f6e4c505e7) không chứa credential hợp lệ; proxy bên ngoài gắn danh tính và áp chính sách mạng. Cách chặn mặc định rồi xin duyệt từng request đã thất bại, vì người dùng quen bấm đồng ý và danh sách cho phép cứ phình ra.

**Lời khuyên cho architect:** Hãy coi agent như một đoạn mã không đáng tin đang chạy với quyền của người dùng. Đặt credential, chính sách và log ở ngoài tầm với của nó, do nền tảng quản lý tập trung. Đừng dựa vào việc con người duyệt từng hành động; hãy chặn theo mức rủi ro, như thao tác xoá dữ liệu hay gọi API ghi. Bật bảo vệ mặc định, cho phép tắt nhưng phải ghi lý do, rồi dùng chính các lý do đó làm danh sách việc cần cải thiện.

## 5 repo GitHub đáng chú ý trong tuần

| Repo | Ngôn ngữ | Sao trong tuần | Vì sao đáng xem |
|---|---|---|---|
| [google/GNM](https://github.com/google/GNM) | Python | 7.767 | Mô hình hình thể người tham số hoá |
| [fastrepl/anarlog](https://github.com/fastrepl/anarlog) | Rust | 4.169 | Ghi chú họp ưu tiên chạy local |
| [sickn33/agentic-awesome-skills](https://github.com/sickn33/agentic-awesome-skills) | Python | 3.351 | Bộ skill cho agent lập trình |
| [Thysrael/Horizon](https://github.com/Thysrael/Horizon) | Python | 2.685 | Bản tin tự động bằng AI |
| [immich-app/immich](https://github.com/immich-app/immich) | TypeScript | 2.295 | Tự lưu trữ và quản lý ảnh, video |

Số sao lấy từ [bản chụp gitstock ngày 26/12](https://gitstock.org/trending/weekly/2026-12-26).

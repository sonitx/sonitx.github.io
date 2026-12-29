---
layout: post
title: "Bản Tin Solution Architect ngày 29/12/2026: Backdoor anacron, pgvector 1.0, Go và Rust"
date: 2026-12-29 08:00:00 +0700
categories: ["Database", "AI system", "Hiệu năng"]
description: "Bản tin Solution Architect 29/12: backdoor gói anacron, pgvector 1.0 đổi mặc định, Cloudflare tách tokenizer, Go so với Rust và bài học khôi phục dữ liệu."
highlights:
  - "Trước khi nâng pgvector lên 1.0, hãy viết lại các truy vấn lọc theo khoảng cách, vì mặc định mới có thể làm chúng chậm hẳn."
  - "Checksum đúng chỉ cho biết file không bị đổi; muốn tin một bản backup thì phải khôi phục thử vào database trống."
  - "Hãy kiểm tra driver và connection pool trước khi nghĩ đến việc viết lại dịch vụ bằng ngôn ngữ khác."
telegram:
  hook: "Hôm nay: backdoor chạy quyền root trong gói Linux, pgvector mới có truy vấn chậm 78 lần, và backup không khôi phục được."
  items:
    - icon: "🚨"
      title: "Gói anacron trên Debian testing và Ubuntu 26.10 bị cài backdoor"
      text: "Google phát hiện đoạn mã ẩn trong công cụ chạy tác vụ định kỳ này, có thể chạy một file của kẻ tấn công với quyền root. Debian 12, 13 và Ubuntu 24.04, 26.04 LTS an toàn."
      tip: "Kiểm tra phiên bản anacron trên máy cá nhân, máy build và image, rồi cập nhật ngay."
    - icon: "🔎"
      title: "pgvector 1.0 trả đủ kết quả hơn nhưng có truy vấn chậm 78 lần"
      text: "Bản mới của công cụ tìm kiếm vector trong Postgres tự quét thêm khi bộ lọc loại mất kết quả. Truy vấn giới hạn theo khoảng cách vì thế có thể quét rất nhiều dòng vô ích."
      tip: "Tìm các truy vấn lọc theo khoảng cách và viết lại trước khi nâng cấp."
    - icon: "💾"
      title: "Backup đúng checksum nhưng 17 trên 27 bảng không khôi phục được"
      text: "Một công ty phần mềm bán hàng thử khôi phục lần đầu và phát hiện file CSV không phân biệt ô trống với ô thiếu dữ liệu, nên Postgres từ chối nạp."
      tip: "Khôi phục thử vào database trống, rồi backup lại lần nữa để so sánh."
  more:
    - "🤖 Cloudflare tách bước xử lý chữ và ảnh khỏi GPU chạy mô hình"
    - "⚖️ Go và Rust làm cùng một API: driver ảnh hưởng nhiều hơn ngôn ngữ"
    - "⭐ 5 repo GitHub đáng chú ý"
---

Năm bài hôm nay cùng nhắc một điều: **thứ ta tin là ổn thường chỉ là thứ ta chưa kiểm tra.** Một thay đổi trông như tính năng bình thường đã đưa backdoor vào gói anacron và nằm đó khoảng một năm. pgvector 1.0 đổi một giá trị mặc định, khiến kết quả đầy đủ hơn nhưng có truy vấn chậm đi hàng chục lần. Một bản backup có checksum đúng vẫn không nạp lại được phần lớn số bảng. Phép so sánh Go với Rust thì đảo chiều chỉ vì một tuỳ chọn mặc định và cách chọn driver. Riêng Cloudflare cho thấy lợi ích của việc đo từng công đoạn rồi mới tách hệ thống. Cuối bài là 5 repo GitHub đáng chú ý.

## 1. Backdoor nằm trong gói anacron của Debian khoảng một năm

[LWN đưa tin ngày 25/12](https://lwn.net/Articles/1116500/) về backdoor trong anacron, công cụ chạy tác vụ định kỳ, ở các bản đóng gói Debian từ 2.3-46 đến 2.3-53. Đoạn mã được thêm vào tháng 12/2025. Theo [bản tổng hợp của Tenable](https://www.tenable.com/blog/cve-2026-159651-frequently-asked-questions-about-the-anacron-supply-chain-backdoor), nó chạy một file 4 KB với quyền root nếu mã băm khớp giá trị cài sẵn, đồng thời giấu hoạt động khỏi log. Kẻ tấn công vẫn phải đặt được file đó lên máy. Ubuntu 26.10, Kali rolling, Debian testing và unstable bị ảnh hưởng và đã có bản vá; Debian 12, 13 và Ubuntu 24.04, 26.04 LTS thì không. Google, bên phát hiện, chưa ghi nhận khai thác thực tế, nhưng payload gốc vẫn chưa rõ.

**Lời khuyên cho architect:** Máy chủ chạy bản LTS có thể an toàn, nhưng hãy rà cả máy của lập trình viên, runner CI và image nền dùng bản rolling, vì đó là nơi giữ nhiều khoá truy cập. Cập nhật chỉ gỡ backdoor chứ không cho biết nó đã từng được dùng hay chưa, nên máy có người dùng hoặc phần mềm không tin cậy cần được điều tra riêng. Về lâu dài, hãy lưu SBOM cho mỗi image để trả lời câu "ta có dùng gói này không" trong vài phút. Gỡ bớt gói thừa cũng giúp giảm rủi ro. Đánh đổi là bản ổn định an toàn hơn trước kiểu tấn công này nhưng nhận tính năng chậm hơn.

## 2. pgvector 1.0: kết quả đủ hơn, nhưng có truy vấn chậm 78 lần

Efrain Garay [đo pgvector 1.0.0 so với 0.8.6](https://efraingaray.com/en/blog/pgvector-1-0-medido/) (24/12) trên 975.000 embedding 1.536 chiều, dùng chung một index HNSW. Tìm kiếm không lọc gần như không nhanh hơn. Khác biệt đến từ iterative scan, nay được bật mặc định: khi bộ lọc loại mất ứng viên, index quét tiếp để tìm thêm. Với bộ lọc chỉ giữ 1% dữ liệu, bản cũ trả trung bình 0,43 trên 10 dòng, còn bản mới trả đủ 10, đổi lại độ trễ trung vị tăng từ 1,28 lên 17,25 ms. Truy vấn lọc theo ngưỡng khoảng cách chậm hơn 78 lần, từ 1,46 lên 105,86 ms, mà kết quả không đổi. Đây là phép đo của một cá nhân trên một máy.

**Lời khuyên cho architect:** Nếu ứng dụng RAG của bạn lọc theo khách hàng, quyền truy cập hoặc danh mục, bản cũ có thể đang âm thầm trả thiếu kết quả, nên nâng cấp là đáng làm. Trước đó, hãy tìm mọi truy vấn có điều kiện trên khoảng cách và viết lại: lấy LIMIT trong một CTE `MATERIALIZED` rồi mới lọc ở ngoài. Tác giả đã đo và xác nhận cách này. Hãy đo cả số dòng trả về lẫn recall, vì biểu đồ độ trễ đẹp có thể che việc thiếu dữ liệu. Khi bộ lọc rất hẹp, nên thử thêm partial index hoặc phân vùng, và đặt ngân sách độ trễ riêng cho nhóm truy vấn này.

## 3. Cloudflare tách tokenizer và bộ mã hoá ảnh khỏi GPU chạy mô hình

Cloudflare [mô tả TEPD](https://blog.cloudflare.com/tepd-disaggregation/) (23/12), kiến trúc chia suy luận LLM thành bốn dịch vụ mở rộng độc lập: tokenize trên CPU, mã hoá ảnh, prefill và decode. Khi biết trước số token và phần nào đã có trong cache, bộ định tuyến chọn được GPU phù hợp hơn. Hãng công bố p95 thời gian ra token đầu tiên giảm từ 10,31 xuống 4,96 giây trong production, trong khi lượng token prompt mỗi giây tăng 24,2%. Tuy vậy, chính họ lưu ý cơ cấu lưu lượng và số máy khác nhau giữa hai giai đoạn so sánh. Với prompt một triệu token, tokenize từ xa còn làm trung vị tăng từ 1,01 lên 1,43 giây.

**Lời khuyên cho architect:** Kiến trúc này dành cho nơi vận hành nhiều GPU và có tải đa phương thức. Với vài máy, chạy gộp vẫn dễ vận hành hơn, vì mỗi lần tách lại thêm một chặng mạng, một kiểu lỗi và một cấu hình co giãn. Điều áp dụng được ngay là đo riêng thời gian chờ, tokenize, mã hoá ảnh và prefill để biết GPU đang chờ ở đâu. Sau đó, hãy ưu tiên định tuyến theo cache trước khi mua thêm máy. Nếu bạn đang cân nhắc tách prefill và decode, hãy đọc thêm phần về [Infire trong bản tin 26/12](/posts/ban-tin-solution-architect-26-12-2026-debezium-postgres-ai-agent/) để hình dung chi phí chuyển KV cache giữa các máy.

## 4. Go và Rust làm cùng một API: driver quan trọng hơn ngôn ngữ

Aleksei Aleinikov [viết cùng một API đơn hàng bằng Go và Rust](https://www.alekseialeinikov.com/en/blog/topics/programming/go-vs-rust-backend-api-benchmark) (23/12), chạy trên PostgreSQL 18 với 2 CPU và 512 MB. Khi Rust dùng sqlx với cấu hình mặc định, Go đạt nhiều request mỗi giây hơn từ 27% đến 60%. Một phần nguyên nhân là sqlx kiểm tra kết nối trước mỗi lần lấy ra dùng. Đổi sang tokio-postgres, Rust lại hơn Go từ 6% đến 11%. Chênh lệch giữa hai driver Rust vì thế lớn hơn chênh lệch giữa hai ngôn ngữ. Rust có lợi thế rõ hơn về bộ nhớ và CPU mỗi request, còn Go biên dịch nhanh hơn. Tác giả đo trên một máy ARM64, bộ tạo tải chạy cùng máy.

**Lời khuyên cho architect:** Khi một dịch vụ chủ yếu gọi database, hãy đếm số lượt đi về mỗi request, xem lại cấu hình pool và câu SQL trước khi bàn chuyện đổi ngôn ngữ. Viết lại chỉ đáng khi dịch vụ nặng CPU hoặc bị giới hạn bộ nhớ, và đội đã có người vững ngôn ngữ mới. Nếu tắt bước kiểm tra kết nối của sqlx, hãy đặt thời gian sống cho kết nối và thử lại khi truy vấn lỗi, vì bạn vừa bỏ một lớp bảo vệ. Khi tự benchmark, hãy so sánh ít nhất hai driver cho mỗi ngôn ngữ và đặt bộ tạo tải ở máy riêng cho đáng tin.

## 5. Backup đúng checksum nhưng 17 trên 27 bảng không nạp lại được

Ridam Agrawal, người sáng lập phần mềm bán hàng Easinvy, [kể lại hai lần diễn tập khôi phục](https://easinvy.com/notes/test-database-backup) (23/12). Bản backup gồm mỗi bảng một file CSV và luôn qua bước kiểm tra checksum. Ở lần thử đầu, 17 trên 27 bảng bị từ chối, vì file ghi chuỗi rỗng và NULL giống hệt nhau, nên lệnh `COPY` của PostgreSQL hiểu ô trống là NULL. Lần thứ hai, khôi phục riêng một cửa hàng theo đúng hướng dẫn chỉ nạp được 6 trên 26 file. Đội còn phát hiện backup đã ngừng chạy sáu tuần do một bảng mới chưa được khai báo mà không có cảnh báo nào. Các lỗi nạp dữ liệu này đã được sửa.

**Lời khuyên cho architect:** Hãy coi khôi phục là một tính năng có kiểm thử tự động, chạy định kỳ và sau mỗi lần đổi schema. Quy trình gọn nhất là nạp vào database trống, backup lần nữa rồi so sánh hai bản. Dữ liệu thử cần có chuỗi rỗng, dấu phẩy, dấu nháy, xuống dòng và tiếng Việt có dấu. Với khôi phục toàn hệ thống, `pg_dump` hoặc backup vật lý kèm WAL phù hợp hơn; CSV chỉ nên dùng khi xuất dữ liệu cho một khách hàng. Hãy cảnh báo theo tuổi của bản backup thành công gần nhất, không chỉ khi tác vụ báo lỗi. Cuối cùng, nhờ người khác làm theo tài liệu và ghi lại thời gian khôi phục.

## 5 repo GitHub đáng chú ý trong tuần

| Repo | Ngôn ngữ | Sao tăng | Vì sao đáng xem |
|---|---|---|---|
| [nextlevelbuilder/ui-ux-pro-max-skill](https://github.com/nextlevelbuilder/ui-ux-pro-max-skill) | Python | 7.935 (tuần) | Skill hướng dẫn agent thiết kế giao diện |
| [0x0funky/agent-sprite-forge](https://github.com/0x0funky/agent-sprite-forge) | Python | 1.780 (tuần) | Skill cho agent tạo hình ảnh và game 2D chạy trên trình duyệt |
| [Gamer92000/echo-dot-assist](https://github.com/Gamer92000/echo-dot-assist) | C | 1.523 (tuần) | Biến loa Echo thành trợ lý giọng nói cục bộ; mã chưa được kiểm định, có thể làm hỏng thiết bị |
| [opendatalab/MinerU](https://github.com/opendatalab/MinerU) | Python | 1.076 (ngày) | Chuyển PDF, tài liệu Office thành Markdown hoặc JSON cho hệ thống RAG |
| [NVIDIA/warp](https://github.com/NVIDIA/warp) | Python | 680 (ngày) | Viết hàm Python chạy trên GPU cho mô phỏng, robot và học máy |

Ba repo đầu lấy từ [bản chụp tuần của gitstock ngày 28/12](https://gitstock.org/trending/weekly/2026-12-28). MinerU và Warp lấy từ [bảng trending ngày](https://gitstock.org/trending) cùng hôm, vì phần lớn bảng tuần đã xuất hiện trong các bản tin trước.

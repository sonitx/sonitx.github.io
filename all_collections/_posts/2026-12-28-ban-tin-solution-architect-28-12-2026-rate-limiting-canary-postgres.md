---
layout: post
title: "Bản Tin Solution Architect ngày 28/12/2026: Rate limiting toàn cầu, canary cấu hình, Postgres"
date: 2026-12-28 08:00:00 +0700
categories: ["Hệ phân tán", "Kiến trúc hệ thống", "Database"]
description: "Bản tin cho Solution Architect 28/12: rate limiting toàn cầu ở Cloudflare, canary cấu hình của Grab, đồ thị của Netflix, bộ nhớ Postgres và REFLEX cho Rust."
highlights:
  - "Bộ đếm toàn cầu có thể trễ, nên hãy giữ thêm giới hạn cục bộ để vẫn được bảo vệ khi mất đồng bộ."
  - "Thay đổi cấu hình cũng cần canary, và khi không đọc được chỉ số sức khoẻ thì đừng mở rộng thêm người dùng."
  - "Bản sao chỉ đọc nên dựng lại được từ nguồn gốc, ghi idempotent và được đối soát định kỳ với một bản khác."
telegram:
  hook: "Hôm nay: chặn lạm dụng API, tránh sập vì đổi cấu hình, và lý do Postgres báo hết bộ nhớ khi RAM vẫn trống."
  items:
    - icon: "🚦"
      title: "API key bị lạm dụng từ nhiều nơi? Cloudflare đã đếm được"
      text: "Trước đây mỗi trung tâm dữ liệu đếm riêng, nên một key gọi từ nhiều nơi có thể vượt hạn mức mà không ai phát hiện. Bản mới gộp thành một con số chung."
      tip: "Vẫn nên giữ giới hạn ở từng nơi, vì số đếm chung có thể đến trễ."
    - icon: "🐤"
      title: "Grab thử cấu hình mới trên một nhóm nhỏ trước"
      text: "Trước đây, một thay đổi được duyệt là tới mọi người dùng cùng lúc. Giờ Grab mở dần từng nhóm và quay lại bản cũ được nếu có lỗi."
      tip: "Làm trước với cấu hình rủi ro cao như giá, định tuyến, hạn mức."
    - icon: "🐘"
      title: "Postgres báo hết bộ nhớ dù còn 4,5 GiB RAM trống"
      text: "ClickHouse kể lại sự cố: một extension nạp sẵn mô hình lớn, khiến máy không mở thêm được kết nối nào."
      tip: "Thử mỗi extension nạp sẵn ở số kết nối tối đa trước khi lên production."
  more:
    - "🎬 Netflix nối dữ liệu quảng cáo từ nhiều dịch vụ thành một đồ thị"
    - "🦀 REFLEX báo cáo 48 bug trong các hệ thống Rust"
    - "⭐ 5 repo GitHub đáng chú ý"
---

Năm bài hôm nay cùng chạm vào một câu hỏi: **hệ thống nên làm gì khi trạng thái nó đang thấy khác với trạng thái thật?** Bộ đếm rate limiting của Cloudflare luôn trễ một chút so với lưu lượng toàn cầu. Đồ thị quảng cáo của Netflix chạy sau dữ liệu gốc vài giây. Grab phải quyết định có mở rộng một thay đổi cấu hình hay không khi chỉ số sức khoẻ bị thiếu. Với Postgres, máy còn trống nhiều RAM mà kernel vẫn từ chối cấp phát. Cuối cùng, REFLEX tìm cách chứng minh mã Rust đang chạy khớp với đặc tả. Điểm chung của các thiết kế tốt là nói rõ độ trễ chấp nhận được và chọn sẵn cách xử lý an toàn. Cuối bài là 5 repo GitHub đáng chú ý.

## 1. Cloudflare đếm request trên toàn cầu mà không làm chậm request

Rate limiting của Cloudflare trước đây đếm riêng ở từng trung tâm dữ liệu, nên một API key gọi từ nhiều nơi có thể vượt tổng hạn mức mà không nơi nào phát hiện. Bản [rate limiting toàn cầu](https://blog.cloudflare.com/global-rate-limiting/) gộp các bộ đếm này bằng cơ chế sao chép bất đồng bộ theo tầng. Theo số liệu của hãng, khoảng 99% bộ đếm chỉ tăng ở một nơi, vì vậy hệ thống chỉ sao chép khi thấy cùng một khoá xuất hiện ở trung tâm thứ hai. Đổi lại, một phần request có thể lọt qua khi lưu lượng tăng đột ngột. Nếu mất đồng bộ, giới hạn cục bộ vẫn có hiệu lực. Tính năng đang ở mức truy cập sớm.

**Lời khuyên cho architect:** Trước khi xây bộ đếm toàn cục, hãy hỏi việc vượt hạn mức trong vài giây gây thiệt hại gì. Nếu mục đích là bảo vệ hạ tầng, bộ đếm gần đúng cộng với giới hạn cục bộ thường là đủ. Nếu hạn mức gắn với tiền hoặc hợp đồng, bạn cần một nơi ghi nhận chính xác và phải chấp nhận thêm độ trễ. Hãy đo xem bao nhiêu khoá thực sự xuất hiện ở nhiều vùng, vì con số đó quyết định chi phí sao chép. Cuối cùng, viết rõ hành vi khi mất đồng bộ: tiếp tục phục vụ, chặn lại, hay lùi về giới hạn cục bộ.

## 2. Grab đưa canary vào thay đổi cấu hình

Nền tảng GrabX quản lý khoảng 24.000 cấu hình và xử lý chừng 634 thay đổi mỗi ngày, nhưng trước đây mỗi thay đổi được duyệt là tới mọi người dùng cùng lúc. Grab [xây một lớp canary](https://engineering.grab.com/canary-rollout) nằm giữa bước duyệt và bước phát hành. Người dùng được chia nhóm ổn định bằng hàm băm trên ID, còn rollback khôi phục đúng bản chụp trước khi thay đổi. Ba lần kiểm tra lỗi liên tiếp sẽ dừng tiến trình, và thiếu dữ liệu sức khoẻ cũng bị tính là lỗi. Điểm đáng suy nghĩ là chủ cấu hình đã tắt canary ở khoảng 92% thay đổi đủ điều kiện, với lý do phổ biến nhất là rủi ro thấp.

**Lời khuyên cho architect:** Hãy xem cấu hình như mã nguồn: có phiên bản, người duyệt, phát hành từng phần và nút quay lại. Bắt đầu với nhóm cấu hình rủi ro cao như giá, định tuyến, hạn mức. Con số 92% cho thấy công cụ tốt vẫn bị bỏ qua nếu đội không có sẵn chỉ số phù hợp, nên hãy gắn mặc định vài chỉ số nền của từng dịch vụ. Lưu ý rằng ở tỷ lệ phơi nhiễm thấp, chỉ số tổng có thể che mất lỗi; so sánh nhóm canary với nhóm đối chứng sẽ đáng tin hơn. Với ứng dụng di động, mỗi giai đoạn cần kéo dài nhiều ngày vì client lưu cache.

## 3. Netflix dựng đồ thị thực thể quảng cáo theo thời gian thực

Dữ liệu quảng cáo của Netflix nằm ở nhiều dịch vụ, nên các câu hỏi đi ngược quan hệ, chẳng hạn nhà quảng cáo nào có line item gặp rủi ro, rất khó trả lời qua API sẵn có. Đội kỹ thuật [dựng một đồ thị chỉ đọc](https://netflixtechblog.com/building-a-real-time-ads-entity-graph-68e747e53371) trên Amazon Neptune, cập nhật bằng CDC và Flink. Đồ thị có khoảng 65 triệu đỉnh và 100 triệu cạnh. Với một thực thể được đo, độ trễ là 3 giây ở P50 và 10 giây ở P99. ID được sinh tất định, thao tác ghi idempotent, nên phát lại sự kiện hay nhận sai thứ tự đều an toàn. Bản ghi trong Iceberg và Neptune được đối chiếu mỗi 30 phút.

**Lời khuyên cho architect:** Đừng thêm tham chiếu ngược vào từng dịch vụ chỉ để phục vụ báo cáo hay tìm kiếm; một read model riêng thường ít gây ràng buộc hơn. Điều kiện là nó phải dựng lại được từ nguồn gốc và không ai được ghi thẳng vào đó. Hãy chốt độ trễ chấp nhận được với người dùng nghiệp vụ, rồi giám sát đúng con số ấy. Đối soát định kỳ là phần không nên cắt, nhất là khi [pipeline CDC có thể mất dữ liệu âm thầm](/posts/ban-tin-solution-architect-26-12-2026-debezium-postgres-ai-agent/). Cũng đừng quên phân quyền: bản sao phải áp đúng quy tắc truy cập của hệ thống gốc.

## 4. Khi Postgres hết bộ nhớ dù RAM còn trống

ClickHouse chạy dịch vụ Postgres với strict overcommit: kernel từ chối cấp phát vượt hạn mức thay vì để OOM killer giết một tiến trình bất kỳ. [Bài viết của họ](https://clickhouse.com/blog/lessons-from-strict-overcommit-on-postgres) kể hai sự cố phát sinh. Sau khi nâng Ubuntu, Ruby 3.3.8 xin một vùng nhớ ảo 384 MiB lúc khởi động khiến bộ thu thập chỉ số ngừng chạy trên máy nhỏ. Ở sự cố thứ hai, extension `pg_tokenizer` nạp sẵn mô hình trong tiến trình cha, nên mỗi kết nối mới đều phải tính thêm phần bộ nhớ đó. Máy 7,5 GiB không tạo được kết nối mới dù còn 4,5 GiB RAM trống. Tác giả vẫn khuyên dùng strict overcommit.

**Lời khuyên cho architect:** Strict overcommit hợp với máy chuyên chạy Postgres, vì một truy vấn thất bại dễ chịu hơn nhiều so với cả cụm phải khởi động lại. Khi bật, hãy đưa `Committed_AS` và `CommitLimit` vào dashboard, vì biểu đồ RAM thông thường sẽ không báo trước sự cố. Tính ngân sách bộ nhớ cho mọi tiến trình trên máy, kể cả agent giám sát và sao lưu. Với mỗi extension trong `shared_preload_libraries`, hãy thử ở số kết nối tối đa, bao gồm kết nối nhàn rỗi, và cân nhắc dùng connection pooler. Sau khi nâng hệ điều hành, kiểm tra cả công cụ phụ trợ chứ không chỉ cơ sở dữ liệu.

## 5. REFLEX chứng minh mã Rust khớp với đặc tả

Murat Demirbas [phân tích bài báo REFLEX](https://muratbuffalo.blogspot.com/2026/12/reflex-verifying-real-world-distributed.html), một phương pháp dùng công cụ Verus để chứng minh mã Rust đã tối ưu tuân theo đặc tả kiểu TLA+. Nhóm tác giả áp dụng cho module lõi của sáu dự án, trong đó có raft-rs, OpenRaft và tầng giao dịch của TiKV. Bài báo cho biết 86% đến 93% mã được giữ nguyên, tìm ra 48 bug với 34 bug mới, và hiệu năng của phần lớn hệ thống chỉ lệch vài phần trăm. Hơn 121.000 dòng chứng minh được viết nhờ AI hỗ trợ, mất 8 đến 42 giờ cho mỗi hệ thống. Con người vẫn phải tự rà soát ranh giới I/O và các giả định về môi trường.

**Lời khuyên cho architect:** Phần lớn hệ thống nghiệp vụ không cần chứng minh hình thức, nhưng chi phí của nó đang giảm và đáng để xem lại. Hãy khoanh vùng phần nhỏ mà sai một lần là mất dữ liệu, như đồng thuận, giao dịch hay cấp khoá, rồi bắt đầu bằng một đặc tả ngắn và model checking. Nếu muốn so sánh hướng tiếp cận, [Specular trong bản tin hôm qua](/posts/ban-tin-solution-architect-27-12-2026-iceberg-flink-rust/) đi tìm phản ví dụ, còn REFLEX xây chứng minh. Dù chọn cách nào, hãy ghi rõ các giả định bên ngoài phạm vi chứng minh, ví dụ dữ liệu đã được ghi bền trước khi gửi thông điệp, và kiểm thử riêng từng giả định đó.

## 5 repo GitHub đáng chú ý trong tuần

| Repo | Ngôn ngữ | Sao tăng | Vì sao đáng xem |
|---|---|---|---|
| [Leonxlnx/cinetic](https://github.com/Leonxlnx/cinetic) | TypeScript | 8.807 (tuần) | Tạo phim giới thiệu sản phẩm bằng mã, qua agent lập trình |
| [openhackai/OpenHack](https://github.com/openhackai/OpenHack) | TypeScript | 3.738 (tuần) | Bộ khung kiểm thử xâm nhập, chỉ dùng trên hệ thống được phép |
| [HKUDS/Vibe-Trading](https://github.com/HKUDS/Vibe-Trading) | Python | 3.586 (tuần) | Ví dụ về agent cho nghiệp vụ giao dịch tài chính |
| [Jakubantalik/transitions.dev](https://github.com/Jakubantalik/transitions.dev) | HTML | 1.165 (tuần) | Thư viện 66 hiệu ứng chuyển động giao diện kèm skill cho agent |
| [google/or-tools](https://github.com/google/or-tools) | C++ | 645 (ngày) | Bộ công cụ tối ưu hoá: xếp lịch, định tuyến, phân bổ tài nguyên |

Bốn repo đầu lấy từ [bản chụp tuần của gitstock ngày 27/12](https://gitstock.org/trending/weekly/2026-12-27). OR-Tools lấy từ [bảng trending ngày](https://gitstock.org/trending) cùng hôm, vì phần còn lại của bảng tuần chủ yếu đã xuất hiện trong các bản tin trước.

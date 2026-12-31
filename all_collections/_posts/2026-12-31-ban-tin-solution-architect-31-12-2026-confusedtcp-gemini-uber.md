---
layout: post
title: "Bản Tin Solution Architect ngày 31/12/2026: Lỗ hổng ConfusedTCP, Google lộ mã Gemini, Uber"
date: 2026-12-31 08:00:00 +0700
categories: ["Kiến trúc hệ thống", "Database", "AI system"]
description: "Bản tin Solution Architect 31/12: lỗ hổng ConfusedTCP trong nhân Linux, Google bị sao chép mã Gemini 4, Uber chuyển 750 PB lên cloud, timeout Postgres bị kẹt."
highlights:
  - "Máy chủ Linux mở cổng TCP và bật cả IPv4 lẫn IPv6 cần chặn tạm ConfusedTCP, vì nhiều bản phân phối chưa có bản vá."
  - "Khi chạy song song hai môi trường dữ liệu, hãy giao quyền ghi mỗi bảng cho đúng một bên và đo độ trễ sao chép."
  - "Đừng coi statement_timeout là chốt chặn cuối cùng trong Postgres; hãy có thêm giới hạn ở tầng kết nối cho client ngừng đọc."
telegram:
  hook: "Hôm nay: lỗi Linux cho phép làm sập máy chủ từ xa, Google bị sao chép mã Gemini 4, và Uber chuyển 750 PB mà không dừng hệ thống."
  items:
    - icon: "🚨"
      title: "Lỗi ConfusedTCP cho phép làm sập máy chủ Linux từ xa"
      text: "Kẻ tấn công không cần đăng nhập, chỉ cần máy mở cổng TCP và bật cả IPv4 lẫn IPv6. Tính đến 30/12, Ubuntu, RHEL và Debian ổn định chưa có bản vá."
      tip: "Thêm luật tường lửa chặn tạm, rồi cập nhật nhân khi có bản vá."
    - icon: "🔑"
      title: "Google bị sao chép mã của hai mô hình Gemini 4"
      text: "Kẻ tấn công vào một môi trường thử nghiệm nhờ lỗ hổng liên quan đến tài khoản nhân viên. Google chưa nói rõ trọng số, tức phần lõi của mô hình, có bị lấy hay không."
      tip: "Bảo vệ môi trường thử nghiệm ngang với production nếu nó chứa tài sản thật."
    - icon: "🚚"
      title: "Uber chuyển 750 PB dữ liệu lên cloud mà không dừng hệ thống"
      text: "Trong khoảng ba năm, kho dữ liệu cũ và mới chạy song song. Mỗi bảng chỉ được ghi ở một nơi, nên hai bên không bao giờ sửa chồng lên nhau."
      tip: "Chốt nơi được quyền ghi cho từng bảng trước khi bắt đầu chuyển."
  more:
    - "🐘 Postgres: truy vấn vẫn chạy dù đã quá thời gian cho phép"
    - "🧱 AI agent khiến việc bỏ bớt các tầng phần mềm trở nên rẻ hơn"
    - "⭐ 5 repo GitHub đáng chú ý"
---

Năm bài cuối năm cùng xoay quanh một câu hỏi: **ranh giới bạn đang tin có thật sự giữ được không?** ConfusedTCP cho thấy một gói tin giả từ Internet có thể làm hỏng bộ nhớ nhân Linux. Google mất mã của hai mô hình Gemini 4 qua một môi trường thử nghiệm tách riêng. Ở Postgres, giới hạn thời gian vẫn kích hoạt đúng lúc nhưng không dừng được truy vấn khi client ngừng đọc. Uber đi theo hướng ngược lại: họ đặt ranh giới quyền ghi thật rõ, nhờ vậy hai kho dữ liệu chạy song song nhiều năm. Bài cuối đặt câu hỏi rộng hơn: khi AI agent làm việc viết code rẻ đi, tầng trung gian nào còn đáng giữ? Cuối bài là 5 repo GitHub đáng chú ý.

## 1. ConfusedTCP: làm hỏng bộ nhớ nhân Linux từ xa

[Juan Agustin Niccolini công bố CVE-2026-157840](https://www.openwall.com/lists/oss-security/2026/12/29/9) ngày 29/12. Lỗi nằm trong phần xử lý TCP của nhân Linux và khai thác được từ xa kể từ bản 3.6 (2012). Theo [bài phân tích của tác giả](https://agus.red/ConfusedTCP), mục tiêu cần mở một cổng TCP và hỗ trợ cả IPv4 lẫn IPv6; kẻ tấn công không cần đăng nhập. Hậu quả tối thiểu là máy sập. Tác giả cũng chạy được mã từ xa, nhưng chỉ trong phòng thí nghiệm, khi đã tắt cơ chế ngẫu nhiên hoá địa chỉ KASLR. Bản vá có trong 7.4, 7.3.11 và 6.18.71; các nhánh 6.12, 6.6 và 6.1 chưa có tính đến 29/12. Mã khai thác đang được giữ lại.

**Lời khuyên cho architect:** Hãy ưu tiên máy nhận kết nối trực tiếp từ Internet. Trong lúc chờ vá, tác giả đề xuất luật tường lửa chặn gói ICMPv4 báo lỗi có trích địa chỉ 127.0.0.6. Riêng đường hầm L2TP qua UDP/IPv6 cần tắt dò MTU, đổi lại kết nối có thể chậm hoặc treo. Cả hai cách mất khi khởi động lại và chỉ áp dụng cho từng network namespace, nên container có IP riêng phải xử lý riêng. Tính đến 30/12, [ComputingForGeeks ghi nhận](https://computingforgeeks.com/linux-kernel-cve-2026-157840/) Ubuntu, RHEL và Debian 12, 13 chưa có nhân đã vá; hãy kiểm tra changelog thay vì số phiên bản. Hãy gộp lần khởi động lại này với bản vá glibc trong [bản tin 30/12](/posts/ban-tin-solution-architect-30-12-2026-ansible-glibc-netflix/).

## 2. Google bị sao chép mã Gemini 4 từ môi trường thử nghiệm

[Google cho biết](https://blog.google/innovation-and-ai/technology/safety-security/unauthorized-exfiltration-testing-environment/) (29/12) kẻ tấn công đã vào một môi trường cloud thử nghiệm tách riêng trong hai ngày 24 và 25/12, qua một lỗ hổng liên quan đến thông tin đăng nhập của nhân viên. Thứ bị lấy là "bản sao mã" của Gemini 4 Hydrogen và Gemini 4 Carbon. Hãng nói đã chặn truy cập, không thấy dấu hiệu mô hình bị sửa hay dữ liệu khách hàng bị xem, và đang làm việc với cơ quan điều tra. Đây là thông tin do Google tự công bố. [Fortune ghi nhận](https://fortune.com/2026/12/30/code-for-powerful-google-gemini-ai-models-stolen-in-christmas-cyberattack/) hãng chưa nói trọng số mô hình có bị sao chép hay không, và Alphabet đã nộp báo cáo 8-K cho cơ quan chứng khoán Mỹ.

**Lời khuyên cho architect:** Hãy xếp hạng môi trường theo thứ nó chứa, không theo tên gọi. Một môi trường thử nghiệm giữ mô hình thật, mã thật hoặc bản sao dữ liệu thật cần được kiểm soát như production. Việc nên làm trước là liệt kê ai và dịch vụ nào đọc được các tài sản đó, thay khoá dài hạn bằng thông tin đăng nhập ngắn hạn, rồi giới hạn đường ra mạng và cảnh báo khi lượng dữ liệu tải ra tăng bất thường. Đánh đổi là đội thử nghiệm làm việc chậm hơn, nên hãy dùng dữ liệu giả hoặc mô hình nhỏ cho phần lớn công việc. Nguyên nhân chi tiết chưa được công bố.

## 3. Uber chuyển 750 PB lên cloud trong khi vẫn chạy production

[Uber kể lại việc chuyển kho dữ liệu](https://www.uber.com/us/en/blog/uber-data-lake/) (14/12, được [InfoQ giới thiệu](https://www.infoq.com/news/2026/12/uber-data-lake-migration/) ngày 30/12) từ Hadoop tự vận hành sang Google Cloud trong khoảng ba năm. Quy mô: 750 PB, 1,5 triệu lõi CPU. Hai kho cùng tồn tại dưới một không gian tên chung, nên truy vấn không cần biết bảng nằm ở đâu. Mỗi bảng chỉ có một nơi được ghi; bản sao bên kia cập nhật bất đồng bộ. Bộ lập lịch theo dõi độ trễ sao chép để chọn nơi chạy, và có thể hoãn job khi dữ liệu đầu vào chưa đủ mới. Uber tự công bố khoảng 99% pipeline chuyển xong mà đội sở hữu không phải sửa, và P90 độ trễ sao chép dưới hai phút.

**Lời khuyên cho architect:** Nguyên tắc đáng mượn nhất là một nơi ghi cho mỗi bảng. Hãy gom các pipeline cùng ghi một bảng thành một lô, chạy thử, chuyển quyền ghi, rồi đảo chiều sao chép để bên cũ vẫn đọc được và còn đường lui. Với từng bảng, so lượng đọc qua ranh giới với lượng thay đổi: đọc nhiều, ít đổi thì sao chép; to, đổi nhiều, ít đọc thì đọc từ xa. Cái giá là chi phí chạy hai hệ thống, và báo cáo phải chấp nhận bản sao có thể cũ. Nếu dữ liệu nhỏ và có thể dừng vài giờ, hãy dừng, sao chép và đối chiếu; cách đó đơn giản hơn nhiều.

## 4. Vì sao statement_timeout không dừng được truy vấn Postgres

[Shridhar Khanal ở Stormatics](https://stormatics.tech/blogs/postgresql-clientwrite-statement-timeout) (28/12) phân tích trường hợp truy vấn chạy quá `statement_timeout` mà không dừng. Khi client ngừng đọc kết quả, bộ đệm mạng đầy và tiến trình Postgres kẹt ở bước gửi dữ liệu, hiện trong `pg_stat_activity` là `ClientWrite`. Lệnh huỷ chỉ được xử lý ở các điểm an toàn, nên timeout đã kích hoạt mà truy vấn vẫn nằm đó. `pg_cancel_backend()` trả về thành công nhưng cũng không có tác dụng, và `transaction_timeout` cũng vậy. Tác giả tái hiện được trên các bản 16 đến 19. `pg_terminate_backend()` thì dừng được, vì nó đóng luôn kết nối thay vì cố gửi thông báo lỗi cho client.

**Lời khuyên cho architect:** Hãy thêm cảnh báo cho phiên `active` chờ ở `ClientWrite` lâu hơn ngưỡng của bạn, và ghi vào runbook rằng trường hợp này cần `pg_terminate_backend()`. Để tự động hoá, có thể đặt `tcp_user_timeout` ở máy chủ, hoặc `query_timeout` nếu dùng PgBouncer. Con số 5 giây và 10 giây trong bài chỉ là giá trị thử nghiệm. Đặt quá thấp sẽ cắt cả client chậm nhưng vẫn khoẻ, và giao dịch đang mở trên kết nối đó cũng mất. Cách sửa gốc nằm ở ứng dụng: đọc kết quả lớn theo từng phần bằng cursor, không vừa đọc vừa gọi dịch vụ khác. Hãy kiểm tra trước các job xuất báo cáo, nơi dễ gặp kiểu đọc này nhất.

## 5. AI agent làm thay đổi bài toán giữ hay bỏ các tầng phần mềm

[Sergey Tselovalnikov cho rằng](https://serce.me/posts/2026-12-29-the-next-wave-of-software-innovation-will-come-from-removing-layers) (29/12) đợt đổi mới tiếp theo của phần mềm sẽ đến từ việc bỏ bớt tầng trung gian. Anh minh hoạ bằng một ứng dụng Spring Boot vài dòng nhưng nằm trên ORM, định tuyến HTTP, JVM và hệ điều hành. Trước đây dùng lại tầng có sẵn gần như luôn rẻ hơn tự viết; AI agent đang làm cán cân đó dịch chuyển. Các ví dụ gồm Redis thay thư viện lớn bằng đoạn mã nhỏ vừa nhu cầu, và GitHub chuyển runtime của Copilot từ Node sang Rust. Đây là bài quan điểm, không có số đo hiệu năng. Tác giả cũng nói rõ anh không kêu gọi bỏ mọi lớp trừu tượng.

**Lời khuyên cho architect:** Hãy bắt đầu từ số đo, không từ cảm hứng viết lại. Một tầng đáng xem xét khi nó chiếm phần đáng kể trong độ trễ hoặc chi phí, hay khi bạn chỉ dùng một phần rất nhỏ của thư viện mà phải gánh toàn bộ lỗ hổng của nó. Ứng viên tốt có phạm vi hẹp, ít thay đổi và có bộ kiểm thử để so kết quả cũ với mới. Đừng tự thay phần mã hoá, driver database hay xử lý giao thức nếu không có người bảo trì lâu dài. Agent giảm chi phí viết lần đầu, còn chi phí vá lỗi, trực sự cố và đào tạo người mới vẫn là của bạn.

## 5 repo GitHub đáng chú ý trong tuần

| Repo | Ngôn ngữ | Sao tăng | Vì sao đáng xem |
|---|---|---|---|
| [sergebulaev/linkedin-skills](https://github.com/sergebulaev/linkedin-skills) | Python | 2.594 (tuần) | Bộ skill soạn bài LinkedIn cho Claude Code và Codex; mặc định chỉ viết nháp, không tự đăng |
| [cursor/plugins](https://github.com/cursor/plugins) | TypeScript | 2.631 (ngày) | Đặc tả và plugin chính thức của Cursor; tham khảo cách đóng gói công cụ cho agent |
| [obra/superpowers](https://github.com/obra/superpowers) | Shell | 580 (ngày) | Quy trình cho coding agent: làm rõ yêu cầu, lập kế hoạch, viết test trước, rồi review |
| [firecrawl/firecrawl](https://github.com/firecrawl/firecrawl) | TypeScript | 504 (ngày) | Tìm và chuyển trang web thành dữ liệu cho agent; tự vận hành được, giấy phép chính là AGPL-3.0 |
| [OpenBMB/VoxCPM](https://github.com/OpenBMB/VoxCPM) | Python | 487 (ngày) | Mô hình chuyển văn bản thành giọng nói có hỗ trợ tiếng Việt, cần khoảng 8 GB VRAM |

Repo đầu lấy từ [bản chụp tuần của gitstock ngày 30/12](https://gitstock.org/trending/weekly/2026-12-30). Bốn repo còn lại lấy từ [bảng trending ngày](https://gitstock.org/trending) cùng hôm, vì phần lớn bảng tuần đã xuất hiện trong các bản tin trước.

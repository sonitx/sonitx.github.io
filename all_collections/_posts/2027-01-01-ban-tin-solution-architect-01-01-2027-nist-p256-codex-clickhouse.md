---
layout: post
title: "Bản Tin Solution Architect ngày 01/01/2027: NIST loại dần P-256, Codex gửi nhầm mã, ClickHouse"
date: 2027-01-01 08:00:00 +0700
categories: ["Kiến trúc hệ thống", "Hiệu năng", "AI system"]
description: "Bản tin Solution Architect 01/01: NIST đặt hạn bỏ P-256, Codex gửi mã nguồn dù đã tắt analytics, false sharing cách 32 KiB và AI agent tối ưu hiệu năng."
highlights:
  - "Kiểm tra cả chuỗi chứng chỉ chứ không chỉ chứng chỉ của bạn, vì trình duyệt sẽ từ chối CA dùng khoá P-256 từ 15/3/2027."
  - "Nút tắt thu thập dữ liệu chỉ là lời hứa của phần mềm; hãy giữ khoá thật ngoài thư mục dự án và kiểm soát đường ra mạng."
  - "Trước khi giao agent tối ưu hiệu năng, hãy chuẩn bị số đo theo từng giai đoạn, bài kiểm tra đúng sai và người duyệt."
telegram:
  hook: "Hôm nay: chứng chỉ web nào sắp bị trình duyệt từ chối, ứng dụng Codex gửi nhầm mã nguồn, và cách dùng AI để tìm chỗ chạy chậm."
  items:
    - icon: "🔐"
      title: "NIST đặt hạn ngừng dùng khoá P-256 sau năm 2027"
      text: "P-256 là loại khoá rất phổ biến trong chứng chỉ web. Trình duyệt còn đi trước: từ 15/3/2027 sẽ từ chối chứng chỉ do một CA (nơi cấp) dùng khoá P-256 ký."
      tip: "Kiểm tra toàn bộ chuỗi chứng chỉ, không chỉ chứng chỉ của bạn."
    - icon: "📤"
      title: "Ứng dụng Codex gửi mã nguồn dù người dùng đã tắt thu thập"
      text: "OpenAI xác nhận lỗi có từ tháng 6, nay đã tắt tính năng này. Thay đổi chưa commit bị gửi đi, và khoá API giả trong bài thử cũng đi theo nguyên văn."
      tip: "Đổi các khoá từng nằm trong file chưa commit nếu bạn dùng ứng dụng này."
    - icon: "⚡"
      title: "Brendan Gregg dùng AI để tìm và sửa chỗ chạy chậm"
      text: "Ông yêu cầu AI đọc dữ liệu đo CPU rồi lập bảng 10 điểm nên tối ưu, kèm mức lợi và mặt trái. Người vẫn duyệt từng thay đổi trước khi áp dụng."
      tip: "Bắt đầu bằng bảng đề xuất, chưa cho AI sửa code ngay."
  more:
    - "🧵 Hai vùng nhớ cách nhau tới 32 KiB vẫn làm chậm nhau trên Apple M5 Pro"
    - "🧪 AI agent viết lại ClickHouse trong khoảng một tuần, và 4 cải tiến được đưa về bản gốc"
    - "⭐ 5 repo GitHub đáng chú ý"
---

Năm bài đầu năm gặp nhau ở một câu hỏi: **điều bạn đang mặc định là đúng đã được đo lại lần cuối khi nào?** P-256 từng là lựa chọn an toàn cho chứng chỉ web, nay có ngày bị loại. Nút tắt analytics trong ứng dụng Codex không chặn được một đường gửi dữ liệu khác. Quy tắc đệm một hai cache line để tránh false sharing không đủ trên một con chip mới. Hai bài còn lại đo lại với chi phí thấp hơn: Brendan Gregg để AI đọc profile và xếp hạng việc cần sửa, còn một kỹ sư ở ClickHouse để agent viết lại cả database nhằm tìm ý tưởng tối ưu. Cả hai đều cần thước đo đáng tin. Cuối bài là 5 repo GitHub.

## 1. NIST đặt hạn loại bỏ P-256, trình duyệt còn đi trước

[NIST cập nhật lộ trình chuyển đổi mật mã](https://csrc.nist.gov/projects/crypto-transitions) ngày 30/12. Các đường cong elliptic dưới 384 bit, gồm P-256 và Ed25519, bị xếp vào nhóm không khuyến khích ngay từ bây giờ và không được phép dùng sau 31/12/2027, trừ một số việc với dữ liệu cũ. RSA và P-384 vào nhóm không khuyến khích sau năm 2028 và dự kiến bị loại sau năm 2032. Theo [bản tin của Feisty Duck](https://www.feistyduck.com/newsletter/issue_144_goodbye_ec-256) (31/12), các mốc này chủ yếu áp dụng cho chính phủ Mỹ. Với web, hạn gần hơn: từ 15/3/2027, Chrome, Edge, Firefox và Apple từ chối chứng chỉ công khai nếu có CA trong chuỗi dùng khoá P-256.

**Lời khuyên cho architect:** Hãy tách thành hai việc. Việc gấp là kiểm tra toàn bộ chuỗi của mọi chứng chỉ công khai; đổi khoá của riêng bạn sang P-384 không sửa được CA phía trên. Xem cả cấu hình tự động gia hạn. Việc dài hơn là lập danh mục nơi dùng mật mã: TLS nội bộ, JWT, SSH, ký phần mềm, thiết bị khó cập nhật. Với trao đổi khoá, ưu tiên X25519MLKEM768 ở nơi client hỗ trợ. Đánh đổi là gói bắt tay lớn hơn và client cũ có thể lỗi, nên hãy thử trên một phần lưu lượng trước. Đừng viết cứng tên thuật toán trong code.

## 2. Codex gửi thay đổi mã nguồn dù đã tắt analytics

[Một báo cáo trên GitHub](https://github.com/openai/codex/issues/71902) (31/12) cho thấy ứng dụng Codex trên máy tính vẫn gửi diff của dự án Git về OpenAI khi người dùng đã tắt cả analytics lẫn tuỳ chọn huấn luyện mô hình. Các khoá giả dùng để thử xuất hiện nguyên văn trong dữ liệu gửi đi. Theo [Gridinsoft](https://blog.gridinsoft.com/codex-sent-code-analytics-off/), một nhân viên OpenAI xác nhận đây là lỗi có từ tháng 6: phần báo cáo thay đổi Git chạy tách khỏi hệ thống analytics chính nên bỏ qua lựa chọn của người dùng. OpenAI nói đã tắt tính năng, không xử lý dữ liệu đã nhận và đang xoá. Hãng không thể cho từng người biết file nào đã bị gửi.

**Lời khuyên cho architect:** Nếu đội của bạn dùng ứng dụng này từ tháng 6, hãy rà các file chưa commit hoặc chưa được Git theo dõi, rồi đổi những khoá từng nằm ở đó. Về lâu dài, bài học áp dụng cho mọi công cụ AI có quyền đọc mã, của bất kỳ hãng nào: nút tắt trên giao diện không thay được kiểm soát ở tầng mạng. Hãy để khoá trong secret manager, chỉ mở thư mục cần thiết, và cho công cụ chạy trong môi trường có danh sách tên miền được phép. Cách này tốn công và không chặn được dữ liệu gửi tới chính tên miền mà công cụ cần, nên vẫn cần bắt gói tin kiểm tra với khoá giả.

## 3. False sharing xuất hiện ở khoảng cách 32 KiB

False sharing xảy ra khi nhiều luồng ghi vào các biến khác nhau nhưng nằm chung cache line, khiến chúng làm chậm nhau. Cách chữa quen thuộc là đệm thêm một vài cache line. [Bài trên orlp.net](https://orlp.net/blog/spooky-false-sharing/) (27/12) cho thấy cách đó có thể không đủ. Trên Apple M5 Pro, mỗi luồng đọc ngẫu nhiên từ một vùng chung chỉ đọc, rồi ghi vào khối riêng của mình. Khi có cả hai thao tác, tốc độ giảm tới 3-4 lần nếu hai vùng nằm gần nhau, và chỉ trở lại bình thường khi cách nhau khoảng 32 KiB. Tác giả nghi bộ nạp trước của CPU nhưng nói rõ là chưa giải thích được. Đây là phép thử tổng hợp trên một máy.

**Lời khuyên cho architect:** Đừng vội đệm mọi cấu trúc dữ liệu lên 32 KiB; cách đó tốn bộ nhớ và có thể làm cache kém hiệu quả hơn. Hãy chỉ quan tâm khi bạn có bộ đếm, hàng đợi hoặc thread pool được ghi liên tục từ nhiều lõi, và thông lượng ngừng tăng khi thêm luồng. Khi đó, thử tách vùng ghi nhiều khỏi vùng đọc chung thành hai lần cấp phát riêng rồi đo lại. Hãy đo trên đúng loại CPU sẽ chạy production, vì máy Mac của lập trình viên có thể cho kết quả khác. Cách bền hơn là giảm ghi chung: cho mỗi luồng một bộ đếm riêng và gộp định kỳ, đổi lại số tổng sẽ trễ một chút.

## 4. Brendan Gregg: từ công cụ đo hiệu năng sang prompt

[Brendan Gregg cho rằng](https://www.brendangregg.com/blog//2026-12-29/performance-prompts.html) (29/12) ngành tối ưu hiệu năng đang vào giai đoạn thứ ba: sau thời của toán học và thời của công cụ là thời của prompt, skill và agent. Prompt ông dùng thật yêu cầu AI lấy profile CPU trong một giờ gần nhất, tìm 10 chỗ nên tối ưu và lập bảng gồm mức tăng tốc dự kiến cùng mặt trái, chưa viết code. Prompt còn dặn bỏ qua việc người khác đang làm, vì AI từng nhiều lần tìm lại lỗi đã sửa nhưng chưa triển khai. Theo ông, cách này giúp sửa hàng chục lỗi hiệu năng mỗi tuần. Người vẫn phải duyệt thay đổi. Gregg hiện làm ở một hãng AI.

**Lời khuyên cho architect:** Điều kiện cần là dữ liệu đo liên tục; nếu chưa có continuous profiling cho các dịch vụ tốn CPU nhất, hãy làm việc đó trước. Sau đó thử đúng trình tự của bài: xin bảng đề xuất, người chọn mục, rồi mới cho agent viết bản sửa và chạy canary. Hãy ghi lại mức tăng tốc dự đoán cạnh mức đo được để biết công cụ đáng tin đến đâu, vì chính Gregg thừa nhận AI có thể nói nghe hay mà không đúng, và chấm điểm chúng khó hơn ông nghĩ. Cái giá là nhiều pull request nhỏ cần duyệt. Với dịch vụ chi phí thấp, hãy bỏ qua.

## 5. Để agent viết lại ClickHouse, rồi mang ý tưởng về bản gốc

[Al Brown ở ClickHouse](https://clickhouse.com/blog/a-database-written-in-blood) (30/12) dùng một mô hình mạnh để điều phối nhiều mô hình rẻ, viết lại ClickHouse bằng ngôn ngữ mới tên Blood trong khoảng một tuần. Anh nói chưa từng đọc hơn 557.000 dòng code đó. Bản đầu chạy bộ truy vấn ClickBench mất 115 giây; sau một đêm tối ưu còn 15 giây. Trên một máy EC2, bản mới nhất đạt 8,53 giây so với 9,09 giây của ClickHouse, nhưng trên máy 192 vCPU thì ClickHouse vẫn nhanh hơn khoảng 10 lần. Số liệu do tác giả tự đo. Phần có giá trị lâu dài là bốn cải tiến được viết lại bằng C++ và đưa vào ClickHouse 27.1.

**Lời khuyên cho architect:** Hãy xem đây là cách làm nghiên cứu rẻ: dựng bản nháp để tìm ý tưởng, rồi viết lại phần đáng giá trong hệ thống chính với quy trình duyệt bình thường. Nó hợp với bài toán có đáp án để so sánh, như truy vấn. Hãy làm trước ba việc: so kết quả với hệ thống gốc, cố định dữ liệu thử, và đo thời gian từng giai đoạn. Trong bài, agent từng bị so sánh sai vì một bên có 909 phần dữ liệu chưa gộp, bên kia chỉ 39. Đừng đưa bản nháp vào production chỉ vì benchmark đẹp; [bản tin 30/12](/posts/ban-tin-solution-architect-30-12-2026-ansible-glibc-netflix/) đã nói về việc agent báo xong nhưng hệ thống chạy tiếp thì hỏng.

## 5 repo GitHub đáng chú ý trong tuần

| Repo | Ngôn ngữ | Sao tăng | Vì sao đáng xem |
|---|---|---|---|
| [ccch1mneyyy/dsh-Go](https://github.com/ccch1mneyyy/dsh-Go) | Dart | 15.456 (tuần) | Ứng dụng cộng đồng để điều khiển coding agent từ điện thoại và máy tính; giấy phép AGPL-3.0 |
| [shinyobjectz/raea](https://github.com/shinyobjectz/raea) | TypeScript | 2.202 (tuần) | Dựng video và đồ hoạ chuyển động từ code ngay trên máy của bạn, có skill cho agent |
| [bytedance/deer-flow](https://github.com/bytedance/deer-flow) | Python | 403 (ngày) | Bộ khung chạy agent dài hơi với agent con, bộ nhớ và sandbox; giấy phép MIT |
| [KeygraphHQ/shannon](https://github.com/KeygraphHQ/shannon) | TypeScript | 178 (ngày) | Đọc mã nguồn rồi khai thác thử để chứng minh lỗ hổng; chỉ chạy trên hệ thống bạn được phép kiểm thử |
| [hatchet-dev/hatchet](https://github.com/hatchet-dev/hatchet) | Go | 22 (ngày) | Điều phối tác vụ nền và workflow bền vững, có retry và giám sát; tự vận hành được, giấy phép MIT |

Hai repo đầu lấy từ [bản chụp tuần của gitstock ngày 31/12](https://gitstock.org/trending/weekly/2026-12-31). Ba repo còn lại lấy từ [bảng trending ngày](https://gitstock.org/trending) cùng hôm, vì phần lớn bảng tuần đã xuất hiện trong các bản tin trước.

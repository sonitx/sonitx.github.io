---
layout: post
title: "Bản Tin Solution Architect ngày 27/12/2026: Iceberg, Flink, Rust"
date: 2026-12-27 08:00:00 +0700
categories: ["Database", "Kiến trúc hệ thống", "Ngôn ngữ lập trình"]
description: "Bản tin cho Solution Architect 27/12: bug trong Apache Iceberg, lưu ý khi nâng Flink 2.4, tốc độ biên dịch Rust, bảo mật hyper và Rust trên GPU."
highlights:
  - "Nhiều engine cùng ghi vào một bảng Iceberg thì phải kiểm thử xung đột commit cho từng cặp thao tác."
  - "Khoan nâng Flink 2.4.0 nếu job phụ thuộc unaligned checkpoint, vì khôi phục có thể âm thầm mất source split."
  - "Khi chọn dependency, hãy xem cả số maintainer và năng lực xử lý báo cáo bảo mật của dự án."
---

Bản tin hôm nay xoay quanh một câu hỏi quen thuộc với người làm kiến trúc: **hệ thống đúng đến đâu, và ta kiểm chứng điều đó bằng cách nào?** Một công cụ kiểm chứng tự động tìm ra hàng loạt lỗi trong Apache Iceberg. Apache Flink ra phiên bản mới kèm một giới hạn có thể làm mất dữ liệu. Ở tầng ngôn ngữ, trình biên dịch Rust đang trả giá tốc độ để đổi lấy tính đúng đắn, còn maintainer thư viện HTTP hyper bị quá tải vì báo cáo bảo mật do AI viết. Cuối cùng là một thử nghiệm chạy mã Rust thông thường trên GPU. Mỗi mục đều có lời khuyên để bạn áp dụng vào dự án, cùng 5 repo GitHub nổi bật trong tuần.

## 1. Săn bug trong Apache Iceberg bằng Specular

Jack Vanlightly dùng [Specular](https://jack-vanlightly.com/blog/2026/12/19/what-i-found-running-specular-on-apache-iceberg-core), công cụ tự suy ra đặc tả TLA+ từ mã nguồn, chạy model checking rồi tái hiện phản ví dụ trên code thật. Sau 7,5 giờ, công cụ báo 65 bug trong module core của Iceberg, trong đó 56 được xem là mới; tác giả lưu ý con số mới này có thể cao hơn thực tế. Tất cả đều ảnh hưởng đến bảng Format v3. Có lỗi khiến mọi lần quét sau đó đều thất bại, có lỗi tranh chấp khi expire snapshot qua REST catalog có thể xoá dữ liệu đang dùng.

**Lời khuyên cho architect:** Định dạng bảng mở không tự bảo đảm an toàn khi nhiều engine cùng ghi. Trước khi cho Spark, Flink hay một SDK tự viết cùng ghi vào một bảng, hãy lập danh sách engine nào được quyền ghi, thao tác nào chạy đồng thời và ai chịu trách nhiệm bảo trì snapshot. Viết kiểm thử xung đột commit cho từng cặp thao tác, nhất là compaction, expire snapshot và ghi mới. Nếu đang cân nhắc Format v3, hãy thử trên dữ liệu không quan trọng trước, theo dõi các issue liên quan và chuẩn bị sẵn phương án khôi phục bảng.

## 2. Apache Flink 2.4.0 và những điều cần biết trước khi nâng cấp

[Apache Flink 2.4.0](https://flink.apache.org/2026/12/22/apache-flink-2.4.0-release-announcement/) bổ sung kiểu UUID, join `LATERAL SNAPSHOT`, DataFrame API cho Python và State Catalog chỉ đọc để truy vấn checkpoint, savepoint bằng SQL. Bản này cũng có thay đổi phá vỡ tương thích: ép kiểu BYTES sang STRING giờ báo lỗi khi gặp UTF-8 sai, và một số khoá cấu hình cũ bị xoá. Đáng chú ý nhất, khôi phục từ unaligned checkpoint có thể âm thầm làm mất source split.

**Lời khuyên cho architect:** Đừng nâng cấp nền tảng streaming chỉ vì có tính năng mới. Hãy đọc mục giới hạn đã biết trước tiên, tắt unaligned checkpoint cho đến khi bản 2.4.1 sửa lỗi, hoặc hoãn nâng cấp nếu job của bạn phụ thuộc vào nó để chịu backpressure. Rà lại file cấu hình để tìm khoá đã bị xoá và kiểm tra dữ liệu đầu vào có byte không hợp lệ hay không. Nên diễn tập khôi phục từ savepoint trên môi trường staging rồi đối soát số bản ghi giữa nguồn và đích.

## 3. Trình biên dịch Rust: đánh đổi tốc độ lấy tính đúng đắn

Trong [bản cập nhật hiệu năng cuối năm](https://nnethercote.github.io/2026/12/22/how-to-speed-up-the-rust-compiler-in-december-2026.html), Nicholas Nethercote cho biết thời gian biên dịch trung bình từ đầu tháng 11 đến 20/12 chậm đi 0,89%. Nguyên nhân là trait solver mới được bật mặc định; nhiều tối ưu trong cùng giai đoạn đã bù lại khoảng ba phần tư mức chậm ban đầu. Những cải thiện lớn đến từ việc đẩy phân tích lên giai đoạn sớm hơn và bỏ công việc thừa.

**Lời khuyên cho architect:** Thời gian build là một chỉ số của kiến trúc, vì nó quyết định tốc độ phản hồi của cả đội. Hãy đo thời gian build sạch và build tăng dần trong CI, lưu lại theo từng phiên bản toolchain để phát hiện thoái lui sớm. Khi nâng Rust, thử trên crate lớn nhất và các crate dùng nhiều generic trước. Nếu build chậm, hãy xem lại cách chia crate và các phụ thuộc nặng trước khi mua thêm máy. Bài học tối ưu ở đây cũng áp dụng cho hệ thống của bạn: tìm việc thừa để bỏ trước, rồi mới làm việc cần thiết nhanh hơn.

## 4. Chi phí bảo mật của hyper đang tăng

Sean McArthur, maintainer của thư viện HTTP hyper, [kể rằng](https://seanmonstar.com/blog/rising-cost-of-hyper-security/) đến giữa tháng 12 ông nhận 86 báo cáo bảo mật trong năm, so với dưới 10 mỗi năm trước đây. Phần lớn do LLM viết, dài dòng và thường sai, trùng hoặc đã biết. Chỉ 1 báo cáo trở thành advisory và 29 là bug được sửa. Mỗi báo cáo vẫn đòi hỏi điều tra cẩn thận, trong khi kinh phí không tăng tương ứng.

**Lời khuyên cho architect:** Khi chọn dependency, đừng chỉ nhìn tính năng và hiệu năng. Hãy xem dự án có bao nhiêu maintainer, ai xử lý báo cáo bảo mật, tốc độ phát hành bản vá ra sao và có nguồn tài trợ không. Với thư viện nằm trên đường đi của request, hãy lập quy trình cập nhật định kỳ và tự động cảnh báo advisory. Nếu công ty phụ thuộc nhiều vào một dự án, đóng góp kinh phí hoặc công sức là khoản đầu tư giảm rủi ro. Và nếu đội bạn dùng AI để tìm lỗ hổng, hãy tự tái hiện được lỗi trước khi gửi báo cáo cho upstream.

## 5. Mã Rust thông thường vượt CUDA tối ưu trên một số GPU

[VectorWare công bố](https://www.vectorware.com/blog/beating-cuda-with-ordinary-rust/) cách ánh xạ `std::thread` thành warp và portable SIMD thành lane trên GPU. Với bài toán Smith-Waterman, họ đạt nhanh hơn CUDASW++ 4.0 từ 4% đến 18% tuỳ dòng GPU. Đây là số do chính công ty công bố, mức 18% chỉ xuất hiện trên GB10, và portable SIMD vẫn cần Rust nightly.

**Lời khuyên cho architect:** Đây là hướng đáng theo dõi, chưa phải lựa chọn cho production. Chi phí lớn của GPU thường nằm ở việc duy trì một mã nguồn riêng và tìm người biết CUDA, nên khả năng dùng chung mã cho CPU và GPU rất hấp dẫn. Trước khi tin con số, hãy tự đo trên phần cứng và dữ liệu của bạn, tính cả thời gian truyền dữ liệu vào GPU. Ghi quyết định vào ADR kèm điều kiện xem lại, ví dụ khi portable SIMD ổn định và có bên độc lập kiểm chứng kết quả.

## 5 repo GitHub đáng chú ý trong tuần

| Repo | Ngôn ngữ | Sao trong tuần | Vì sao đáng xem |
|---|---|---|---|
| [Ray-lea/Argus](https://github.com/Ray-lea/Argus) | Rust | 11.506 | Task manager hiện đại cho Windows |
| [kalil0321/reverse-api-engineer](https://github.com/kalil0321/reverse-api-engineer) | Python | 4.978 | Biến website thành API client có kiểu |
| [NVIDIA/garak](https://github.com/NVIDIA/garak) | Python | 2.675 | Quét lỗ hổng cho ứng dụng LLM |
| [deepseek-ai/3FS](https://github.com/deepseek-ai/3FS) | C++ | 2.137 | File system phân tán cho tải AI |
| [mlflow/mlflow](https://github.com/mlflow/mlflow) | Python | 934 | Đánh giá và giám sát ứng dụng AI |

Số sao lấy từ [bản chụp gitstock ngày 26/12](https://gitstock.org/trending/weekly/2026-12-26).

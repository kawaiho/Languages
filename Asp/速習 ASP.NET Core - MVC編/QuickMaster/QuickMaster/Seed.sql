DELETE FROM Book;

INSERT INTO Book(Title, Price, Publisher, Sample) VALUES(N'独習C# 第5版', 4180, N'翔泳社', 1);
INSERT INTO Book(Title, Price, Publisher, Sample) VALUES(N'Vue 3 フロントエンド開発の教科書', 3960, N'技術評論社', 1);
INSERT INTO Book(Title, Price, Publisher, Sample) VALUES(N'これからはじめるVue.js 3実践入門', 3740, N'SBクリエイティブ', 0);
INSERT INTO Book(Title, Price, Publisher, Sample) VALUES(N'基礎からしっかり学ぶC#の教科書', 3190, N'日経BP社', 1);
INSERT INTO Book(Title, Price, Publisher, Sample) VALUES(N'Rails 7ポケットリファレンス', 3520, N'技術評論社', 0);

SELECT * FROM Book;
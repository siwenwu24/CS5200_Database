# Author: Siwen Wu
# Description: Print table structure and first 5 rows for all tables in film-sales.db and music-sales.db

library(DBI)
library(RSQLite)

# 通用函数：打印某个数据库的所有表结构 + 前5行数据
inspect_db <- function(db_file, db_label) {
  cat("\n============================\n")
  cat("🔍 Inspecting:", db_label, "\n")
  cat("============================\n")
  
  # 连接数据库
  conn <- dbConnect(SQLite(), db_file)
  
  # 获取所有表
  tables <- dbListTables(conn)
  cat("📦", db_label, "共有", length(tables), "张表:\n")
  cat(paste0("• ", tables), sep = "\n")
  
  # 遍历每张表
  for (table in tables) {
    cat("\n📄 表名:", table, "\n")
    
    # 获取字段信息
    schema <- dbGetQuery(conn, paste0("PRAGMA table_info(", table, ");"))
    cat("🔧 表结构:\n")
    print(schema)
    
    # 获取前 5 行数据
    cat("📌 前 5 行样例数据:\n")
    rows <- dbGetQuery(conn, paste0("SELECT * FROM ", table, " LIMIT 5;"))
    print(rows)
  }
  
  # 断开连接
  dbDisconnect(conn)
  cat("\n✅ Done inspecting", db_label, "\n")
}




# 🔍 检查 film-sales.db
inspect_db("film-sales.db", "film-sales.db")

# 🔍 检查 music-sales.db
inspect_db("music-sales.db", "music-sales.db")

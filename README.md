# E300 MTK — MediaTek MT6750 Android 8.1 GSI Porting & Low-Level Troubleshooting

本项目记录了在 **MediaTek MT6750（ARM64-v8a）** 定制学习机/平板（E300）上移植 **Android 8.1 AOSP GSI（phhusson v32 A-only）** 过程中的底层排障记录、音频 HAL 崩溃死锁根因分析、Magisk 属性绕过方案、启动脚本、配置文件与完整 `logcat` 对比日志。

---

## 📂 仓库结构

```text
E300_MTK/
├── README.md                                  # 仓库总览（本文档）
├── MT6750_GSI_Porting_Guide.md                # MT6750 Android 8.1 GSI 完整移植与排障指南
├── Low_Level_Troubleshooting_Walkthrough.md   # 底层崩溃死锁与音频恢复排障实战复盘
├── recovery_detail.png                        # Recovery / 分区与环境细节截图
├── LICENSE                                    # 开源协议
└── mt6750-gsi-porting/
    ├── README.md                              # 移植指南（模块内副本）
    ├── modifications_summary.md               # 底层修改汇总（VINTF Manifest 等）
    ├── manifest.xml                           # 修改后的 /vendor/manifest.xml
    ├── manifest_changes.diff                  # 与原厂 VINTF Manifest 的 unified diff
    ├── audio_effects.xml                      # 音频效果配置调整
    ├── module.prop / system.prop              # Magisk 模块元数据与属性绕过配置
    ├── rw-system.sh                           # 系统挂载与环境适配脚本
    ├── stress_test.sh                         # 重启稳定性压力测试脚本
    ├── logcat.txt                             # 修复前启动崩溃日志
    ├── logcat_after.txt                       # 初步修复后日志
    └── logcat_after_xml.txt                   # 调整 XML 配置后的完整启动日志
```

---

## 🔍 核心内容导航

- **完整移植指南**：[`MT6750_GSI_Porting_Guide.md`](MT6750_GSI_Porting_Guide.md)
- **底层排障复盘**：[`Low_Level_Troubleshooting_Walkthrough.md`](Low_Level_Troubleshooting_Walkthrough.md)
- **修改清单与 Diff**：[`mt6750-gsi-porting/modifications_summary.md`](mt6750-gsi-porting/modifications_summary.md) · [`manifest_changes.diff`](mt6750-gsi-porting/manifest_changes.diff)

### Recovery 细节参考

![Recovery Detail](recovery_detail.png)

---

## License

本项目遵循根目录 [`LICENSE`](LICENSE) 开源协议。

# KenPanel Documentation

Welcome to the KenPanel documentation. KenPanel is a cross-platform client for mainstream Linux panels, currently adapted to 1Panel and DPanel with an extensible community adapter registry.

This documentation site provides guides for users, developers, and contributors.

---

## Documentation Structure

This documentation follows the standard docs site structure compatible with Docusaurus, VitePress, and MkDocs.

```
docs/
├── en/                    # English Documentation
│   ├── DEPLOY.md         # Deployment Guide
│   ├── GUIDE.md          # User Guide
│   └── TESTING.md        # Testing Guide
├── zh-CN/                # 中文文档
│   ├── DEPLOY.md         # 部署指南
│   ├── GUIDE.md          # 用户指南
│   └── TESTING.md        # 测试指南
├── 1PanelOpenAPI/        # API Documentation
│   └── 1PanelV1OpenAPI.json  # Legacy V1 OpenAPI Spec
├── OpenSource/           # Upstream source submodules
│   └── 1Panel/core/cmd/server/docs/swagger.json  # V2 Swagger/OpenAPI Spec
├── development/          # Development Documentation
└── README.md            # This file
```

---

## Quick Links

### For Users

- [Deployment Guide](en/DEPLOY.md) - How to build and deploy the app
- [User Guide](en/GUIDE.md) - Complete user manual
- [Testing Guide](en/TESTING.md) - Testing documentation

### For Developers

- [API Documentation](OpenSource/1Panel/core/cmd/server/docs/swagger.json) - 1Panel V2 API Swagger specification from the 1Panel submodule
- [Development Documentation](development/) - Technical architecture and development guides
- [模块适配与原生UI工作流](../AGENTS.md) - 见 AGENTS.md § 模块适配与原生UI工作流（持续活规范）

### 中文文档

- [部署指南](zh-CN/DEPLOY.md) - 构建和部署应用
- [用户指南](zh-CN/GUIDE.md) - 完整用户手册
- [测试指南](zh-CN/TESTING.md) - 测试文档

---

## Language Selection

Choose your preferred language:

- [English](en/)
- [中文](zh-CN/)

---

## About KenPanel

KenPanel is a Flutter-based cross-platform client for managing 1Panel, DPanel, and other mainstream Linux panels. It provides a unified, intuitive interface for server management.

**Version**: 0.6.2+1

### Features

- **Dashboard**: Real-time server monitoring (CPU, Memory, Disk, Network)
- **Container Management**: Docker container lifecycle, logs, and statistics
- **File Management**: Built-in editor, recycle bin, transfer manager
- **Database Management**: MySQL, PostgreSQL, Redis with full operations
- **Website Management**: SSL certificates, batch operations, domain management
- **AI Management**: Ollama models, AI agent configuration, GPU monitoring
- **System Tools**: ClamAV, Fail2ban, FTP management
- **Runtime Management**: PHP extensions, Node modules, Supervisor
- **Backup & Restore**: Complete backup operations and recovery
- **Multi-server Support**: Switch between multiple 1Panel and DPanel instances
- **Secure Authentication**: 1Panel API key + HMAC-SHA256 signatures; DPanel account sessions

### Supported Platforms

- **Mobile**: Android 7.0+ (API 24+), iOS 16.0+
- **Desktop**: Windows 10+, macOS 13.5+, Linux
- **Web**: Modern browsers

---

## Contributing to Documentation

We welcome contributions to improve our documentation!

### How to Contribute

1. Fork the repository
2. Create a feature branch (`git checkout -b docs/improvement`)
3. Make your changes
4. Submit a pull request

### Documentation Standards

- Use clear, concise language
- Include code examples where appropriate
- Keep formatting consistent
- Update table of contents when adding sections

---

## External Resources

- [1Panel Official Website](https://1panel.cn)
- [1Panel Documentation](https://1panel.cn/docs/)
- [Flutter Documentation](https://docs.flutter.dev)
- [GitHub Repository](https://github.com/IsKenKenYa/1Panel-Client)

---

## License

This documentation is licensed under the same license as the project. See the main repository for details.

---

*Last updated: 2026-03-30*

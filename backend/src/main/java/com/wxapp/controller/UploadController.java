package com.wxapp.controller;

import com.wxapp.common.ApiResult;
import java.io.IOException;
import java.awt.image.BufferedImage;
import java.io.ByteArrayInputStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.Locale;
import java.util.UUID;
import javax.imageio.ImageIO;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.MediaType;
import org.springframework.util.StringUtils;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;

@RestController
@RequestMapping("/api/upload")
public class UploadController {

  @Value("${wx.upload-dir:src/main/resources/static/uploads}")
  private String uploadDir;

  @PostMapping(value = "/image", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
  public ApiResult<String> uploadImage(@RequestParam("file") MultipartFile file) throws IOException {
    if (file.isEmpty()) {
      return ApiResult.fail(400, "文件为空");
    }
    String contentType = file.getContentType();
    boolean isImageType = contentType != null && contentType.toLowerCase(Locale.ROOT).startsWith("image/");
    boolean isOctetStream =
        contentType != null
            && "application/octet-stream".equals(contentType.toLowerCase(Locale.ROOT));
    if (!isImageType && !isOctetStream) {
      return ApiResult.fail(400, "仅支持图片上传");
    }
    // 某些客户端会以 application/octet-stream 上传图片，这里用解码结果兜底校验。
    byte[] bytes = file.getBytes();
    BufferedImage decoded = ImageIO.read(new ByteArrayInputStream(bytes));
    if (decoded == null) {
      return ApiResult.fail(400, "文件不是有效图片");
    }
    if (file.getSize() > 5 * 1024 * 1024) {
      return ApiResult.fail(400, "图片大小不能超过 5MB");
    }

    Path dir = Paths.get(uploadDir);
    Files.createDirectories(dir);

    String original = StringUtils.hasText(file.getOriginalFilename()) ? file.getOriginalFilename() : "image.jpg";
    String ext = ".jpg";
    int idx = original.lastIndexOf('.');
    if (idx >= 0 && idx < original.length() - 1) {
      ext = "." + original.substring(idx + 1).toLowerCase(Locale.ROOT);
    }
    String name =
        LocalDateTime.now().format(DateTimeFormatter.ofPattern("yyyyMMddHHmmss"))
            + "_"
            + UUID.randomUUID().toString().replace("-", "")
            + ext;
    Path target = dir.resolve(name);
    Files.write(target, bytes);

    return ApiResult.ok("/uploads/" + name);
  }
}


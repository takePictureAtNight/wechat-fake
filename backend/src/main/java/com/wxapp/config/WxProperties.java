package com.wxapp.config;

import lombok.Data;
import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.stereotype.Component;

@Data
@Component
@ConfigurationProperties(prefix = "wx.jwt")
public class WxProperties {
  private String secret = "change-me";
  private long expireHours = 720;
}

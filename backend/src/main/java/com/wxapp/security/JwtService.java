package com.wxapp.security;

import com.wxapp.config.WxProperties;
import io.jsonwebtoken.Claims;
import io.jsonwebtoken.Jwts;
import io.jsonwebtoken.security.Keys;
import java.nio.charset.StandardCharsets;
import java.time.Instant;
import java.util.Date;
import javax.crypto.SecretKey;
import org.springframework.stereotype.Service;

@Service
public class JwtService {
  private final WxProperties wxProperties;

  public JwtService(WxProperties wxProperties) {
    this.wxProperties = wxProperties;
  }

  private SecretKey key() {
    byte[] bytes = wxProperties.getSecret().getBytes(StandardCharsets.UTF_8);
    if (bytes.length < 32) {
      byte[] padded = new byte[32];
      System.arraycopy(bytes, 0, padded, 0, Math.min(bytes.length, 32));
      for (int i = bytes.length; i < 32; i++) {
        padded[i] = (byte) i;
      }
      bytes = padded;
    }
    return Keys.hmacShaKeyFor(bytes);
  }

  public String createToken(Long userId, String username, String role) {
    Instant now = Instant.now();
    Instant exp = now.plusSeconds(wxProperties.getExpireHours() * 3600);
    return Jwts.builder()
        .subject(String.valueOf(userId))
        .claim("username", username)
        .claim("role", role)
        .issuedAt(Date.from(now))
        .expiration(Date.from(exp))
        .signWith(key())
        .compact();
  }

  public AuthUser parse(String token) {
    Claims claims =
        Jwts.parser().verifyWith(key()).build().parseSignedClaims(token).getPayload();
    Long userId = Long.parseLong(claims.getSubject());
    String username = claims.get("username", String.class);
    String role = claims.get("role", String.class);
    return new AuthUser(userId, username, role);
  }
}

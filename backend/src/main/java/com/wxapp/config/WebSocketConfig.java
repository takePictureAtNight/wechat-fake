package com.wxapp.config;

import com.wxapp.security.JwtService;
import com.wxapp.security.AuthUser;
import java.security.Principal;
import java.net.URLDecoder;
import java.nio.charset.StandardCharsets;
import java.util.Map;
import lombok.RequiredArgsConstructor;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.server.ServerHttpRequest;
import org.springframework.http.server.ServerHttpResponse;
import org.springframework.messaging.simp.config.MessageBrokerRegistry;
import org.springframework.web.socket.WebSocketHandler;
import org.springframework.web.socket.config.annotation.EnableWebSocketMessageBroker;
import org.springframework.web.socket.config.annotation.StompEndpointRegistry;
import org.springframework.web.socket.config.annotation.WebSocketMessageBrokerConfigurer;
import org.springframework.web.socket.server.HandshakeInterceptor;
import org.springframework.web.socket.server.support.DefaultHandshakeHandler;

@Configuration
@EnableWebSocketMessageBroker
@RequiredArgsConstructor
public class WebSocketConfig implements WebSocketMessageBrokerConfigurer {
  private final JwtService jwtService;

  @Override
  public void configureMessageBroker(MessageBrokerRegistry registry) {
    registry.enableSimpleBroker("/topic");
    registry.setApplicationDestinationPrefixes("/app");
  }

  @Override
  public void registerStompEndpoints(StompEndpointRegistry registry) {
    registry
        .addEndpoint("/ws")
        .setAllowedOriginPatterns("*")
        .addInterceptors(new JwtHandshakeInterceptor(jwtService))
        .setHandshakeHandler(new UserIdHandshakeHandler());
  }

  static class JwtHandshakeInterceptor implements HandshakeInterceptor {
    private final JwtService jwtService;

    JwtHandshakeInterceptor(JwtService jwtService) {
      this.jwtService = jwtService;
    }

    @Override
    public boolean beforeHandshake(
        ServerHttpRequest request,
        ServerHttpResponse response,
        WebSocketHandler wsHandler,
        Map<String, Object> attributes) {
      // token 优先从 query 参数取：ws://host/ws?token=xxx
      // Flutter 原生 WebSocket 支持 headers，但为了兼容性这里统一走 query。
      String raw = request.getURI().getQuery();
      String token = null;
      if (raw != null && !raw.isBlank()) {
        for (String kv : raw.split("&")) {
          int idx = kv.indexOf('=');
          if (idx <= 0) continue;
          String k = kv.substring(0, idx);
          String v = kv.substring(idx + 1);
          if ("token".equals(k)) {
            token = URLDecoder.decode(v, StandardCharsets.UTF_8);
            break;
          }
        }
      }
      if (token == null || token.isBlank()) return false;
      try {
        AuthUser u = jwtService.parse(token);
        attributes.put("userId", u.getUserId());
        return true;
      } catch (Exception e) {
        return false;
      }
    }

    @Override
    public void afterHandshake(
        ServerHttpRequest request,
        ServerHttpResponse response,
        WebSocketHandler wsHandler,
        Exception exception) {}
  }

  static class UserIdHandshakeHandler extends DefaultHandshakeHandler {
    @Override
    protected Principal determineUser(
        ServerHttpRequest request, WebSocketHandler wsHandler, Map<String, Object> attributes) {
      Object uid = attributes.get("userId");
      String name = uid == null ? "0" : String.valueOf(uid);
      return () -> name;
    }
  }
}


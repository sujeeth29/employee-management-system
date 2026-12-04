package com.example.employeemanagement.config;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import java.util.HashMap;
import java.util.Map;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.env.EnvironmentPostProcessor;
import org.springframework.core.Ordered;
import org.springframework.core.env.ConfigurableEnvironment;
import org.springframework.core.env.MapPropertySource;
import software.amazon.awssdk.services.secretsmanager.SecretsManagerClient;
import software.amazon.awssdk.services.secretsmanager.model.GetSecretValueRequest;

public class AwsSecretsEnvironmentPostProcessor implements EnvironmentPostProcessor, Ordered {

  @Override
  public void postProcessEnvironment(ConfigurableEnvironment env, SpringApplication app) {
    String secretName = env.getProperty("AWS_SECRET_NAME");
    if (secretName == null || secretName.isBlank()) {
      return; // not set -> fall back to plain env vars (local dev)
    }

    try (SecretsManagerClient client = SecretsManagerClient.create()) {
      String json =
          client
              .getSecretValue(GetSecretValueRequest.builder().secretId(secretName).build())
              .secretString();

      JsonNode node = new ObjectMapper().readTree(json);
      Map<String, Object> props = new HashMap<>();
      props.put("spring.datasource.username", node.get("username").asText());
      props.put("spring.datasource.password", node.get("password").asText());

      env.getPropertySources().addFirst(new MapPropertySource("awsSecretsManager", props));
    } catch (Exception e) {
      throw new IllegalStateException("Could not load secret '" + secretName + "'", e);
    }
  }

  @Override
  public int getOrder() {
    return Ordered.LOWEST_PRECEDENCE;
  }
}
package com.cloudstack.api.controller;

import org.springframework.web.bind.annotation.*;
import java.net.InetAddress;
import java.time.Instant;
import java.util.*;
import java.util.concurrent.CopyOnWriteArrayList;

@RestController
@RequestMapping("/api")
@CrossOrigin(origins = "*")
public class StatusController {

    private final List<Map<String, String>> deployments = new CopyOnWriteArrayList<>(List.of(
        Map.of("id", "1", "service", "Nginx Reverse Proxy", "status", "HEALTHY", "managedBy", "Puppet"),
        Map.of("id", "2", "service", "Spring Boot API", "status", "HEALTHY", "managedBy", "Puppet"),
        Map.of("id", "3", "service", "NRPE Telemetry Agent", "status", "ACTIVE", "managedBy", "Ansible"),
        Map.of("id", "4", "service", "Nagios Core Monitor", "status", "WATCHING", "managedBy", "Nagios")
    ));

    @GetMapping("/health")
    public Map<String, Object> healthCheck() throws Exception {
        Map<String, Object> status = new LinkedHashMap<>();
        status.put("status", "UP");
        status.put("hostname", InetAddress.getLocalHost().getHostName());
        status.put("timestamp", Instant.now().toString());
        status.put("services", deployments);
        status.put("uptime", System.currentTimeMillis());
        return status;
    }

    @PostMapping("/deployments")
    public Map<String, String> addService(@RequestBody Map<String, String> payload) {
        Map<String, String> entry = Map.of(
            "id", String.valueOf(deployments.size() + 1),
            "service", payload.getOrDefault("service", "Custom Worker"),
            "status", "HEALTHY",
            "managedBy", payload.getOrDefault("managedBy", "Puppet")
        );
        deployments.add(entry);
        return entry;
    }

    @GetMapping("/info")
    public Map<String, Object> getInfo() {
        return Map.of(
            "project", "AutoHeal Stack",
            "course", "INT333 DevOps Continuous Assessment 3",
            "architecture", "Zero-Local AWS Cloud Infrastructure",
            "tools", List.of("Terraform", "Ansible", "Puppet", "Nagios Core", "Spring Boot", "React.js")
        );
    }
}

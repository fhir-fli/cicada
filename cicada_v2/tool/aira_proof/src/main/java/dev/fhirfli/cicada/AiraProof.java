package dev.fhirfli.cicada;

import com.google.gson.Gson;
import com.google.gson.JsonArray;
import com.google.gson.JsonElement;
import com.google.gson.JsonObject;
import com.google.gson.JsonParser;
import java.io.FileOutputStream;
import java.io.OutputStreamWriter;
import java.io.PrintWriter;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Paths;
import java.text.SimpleDateFormat;
import java.time.LocalDate;
import java.time.ZoneId;
import java.time.temporal.ChronoUnit;
import java.util.ArrayList;
import java.util.Date;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import org.immregistries.vfa.connect.IISConnector;
import org.immregistries.vfa.connect.model.EvaluationActual;
import org.immregistries.vfa.connect.model.Event;
import org.immregistries.vfa.connect.model.EventType;
import org.immregistries.vfa.connect.model.ForecastActual;
import org.immregistries.vfa.connect.model.ForecastEngineIssue;
import org.immregistries.vfa.connect.model.Service;
import org.immregistries.vfa.connect.model.Software;
import org.immregistries.vfa.connect.model.SoftwareResult;
import org.immregistries.vfa.connect.model.TestCase;
import org.immregistries.vfa.connect.model.TestEvent;
import org.immregistries.vfa.connect.model.VaccineGroup;

/**
 * Sends each case through AIRA's IISConnector (VXU, then QBP Z44, over CDC's
 * SOAP submitSingleMessage) to a running cicada version 2 service, and writes
 * what AIRA's reader made of each reply, one JSON line per case.
 *
 * <p>The connector stamps every message with today's date (MSH-7) and keeps
 * the patient's real birth date, so each case's dates are moved by the days
 * between its assessment date and today. That keeps most ages as CDC wrote
 * them, not all: a whole-month age can change (154 of 1,425 cases on
 * 2026-12-28). The comparison is not affected; it forecasts the dates as
 * sent.
 *
 * <pre>java -cp ... dev.fhirfli.cicada.AiraProof cases.ndjson http://localhost:8081/ out.ndjson</pre>
 */
public final class AiraProof {
  private AiraProof() {}

  public static void main(String[] args) throws Exception {
    if (args.length != 3) {
      System.err.println("usage: AiraProof <cases.ndjson> <service url> <out.ndjson>");
      System.exit(2);
    }
    List<String> lines = Files.readAllLines(Paths.get(args[0]), StandardCharsets.UTF_8);
    Software software = new Software();
    software.setServiceUrl(args[1]);
    software.setService(Service.IIS);
    software.setServiceUserid("cicada");
    software.setServicePassword("cicada");
    software.setServiceFacilityid("CICADAPROOF");
    Gson gson = new Gson();
    int n = 0;
    int problems = 0;
    try (PrintWriter out = new PrintWriter(
        new OutputStreamWriter(new FileOutputStream(args[2]), StandardCharsets.UTF_8))) {
      for (String line : lines) {
        if (line.trim().isEmpty()) {
          continue;
        }
        JsonObject c = JsonParser.parseString(line).getAsJsonObject();
        JsonObject result = runCase(software, c);
        n++;
        if (result.has("error") || result.getAsJsonArray("issues").size() > 0) {
          problems++;
        }
        out.println(gson.toJson(result));
        out.flush();
        if (n % 50 == 0) {
          System.out.println(n + " cases, " + problems + " with reader issues or errors");
          System.out.flush();
        }
      }
    }
    System.out.println(n + " cases, " + problems + " with reader issues or errors");
  }

  private static JsonObject runCase(Software software, JsonObject c) {
    JsonObject r = new JsonObject();
    String id = c.get("id").getAsString();
    r.addProperty("id", id);
    long started = System.currentTimeMillis();
    try {
      LocalDate today = LocalDate.now();
      long shift = ChronoUnit.DAYS.between(
          LocalDate.parse(c.get("assessmentDate").getAsString()), today);
      r.addProperty("shiftDays", shift);
      TestCase testCase = new TestCase();
      testCase.setTestCaseNumber(id);
      testCase.setEvalDate(toDate(today));
      testCase.setPatientDob(shifted(c.get("birthDate").getAsString(), shift));
      testCase.setPatientSex("male".equals(c.get("sex").getAsString()) ? "M" : "F");
      List<TestEvent> events = new ArrayList<>();
      for (JsonElement e : c.getAsJsonArray("doses")) {
        JsonObject d = e.getAsJsonObject();
        TestEvent te = new TestEvent();
        te.setEvent(eventFor(d.get("cvx").getAsString()));
        te.setEventDate(shifted(d.get("date").getAsString(), shift));
        te.setTestCase(testCase);
        events.add(te);
      }
      testCase.setTestEventList(events);

      IISConnector connector = new IISConnector(software, VaccineGroup.getForecastItemList());
      connector.setLogText(true);
      SoftwareResult softwareResult = new SoftwareResult();
      List<ForecastActual> forecasts = connector.queryForForecast(testCase, softwareResult);
      r.addProperty("status", String.valueOf(softwareResult.getSoftwareResultStatus()));

      // The messages, from the connector's own log: one line per message.
      Map<String, List<String>> messages = new LinkedHashMap<>();
      String log = softwareResult.getLogText() == null ? "" : softwareResult.getLogText();
      for (String l : log.split("\n")) {
        if (l.startsWith("MSH|")) {
          String[] f = l.split("\\|", -1);
          String type = f.length > 8 ? f[8].split("\\^")[0] : "?";
          messages.computeIfAbsent(type, k -> new ArrayList<>()).add(l);
        }
      }
      JsonObject m = new JsonObject();
      for (Map.Entry<String, List<String>> e : messages.entrySet()) {
        JsonArray a = new JsonArray();
        e.getValue().forEach(a::add);
        m.add(e.getKey(), a);
      }
      r.add("messages", m);

      JsonArray fa = new JsonArray();
      for (ForecastActual f : forecasts) {
        JsonObject o = new JsonObject();
        o.addProperty("group", f.getVaccineGroup() == null ? null : f.getVaccineGroup().getLabel());
        o.addProperty("cvx", f.getVaccineCvx());
        o.addProperty("doseNumber", f.getDoseNumber());
        o.addProperty("earliest", ymd(f.getValidDate()));
        o.addProperty("due", ymd(f.getDueDate()));
        o.addProperty("overdue", ymd(f.getOverdueDate()));
        o.addProperty("latest", ymd(f.getFinishedDate()));
        o.addProperty("admin", f.getAdmin() == null ? null : f.getAdmin().name());
        o.addProperty("reason", f.getForecastReason());
        fa.add(o);
      }
      r.add("forecasts", fa);

      JsonArray ea = new JsonArray();
      for (TestEvent te : testCase.getTestEventList()) {
        if (te.getEvaluationActualList() == null) {
          continue;
        }
        for (EvaluationActual e : te.getEvaluationActualList()) {
          JsonObject o = new JsonObject();
          o.addProperty("doseCvx", te.getEvent().getVaccineCvx());
          o.addProperty("doseDate", ymd(te.getEventDate()));
          o.addProperty("groupCvx", e.getVaccineCvx());
          o.addProperty("valid", e.getDoseValid());
          o.addProperty("doseNumber", e.getDoseNumber());
          o.addProperty("reason", e.getReasonText());
          ea.add(o);
        }
      }
      r.add("evaluations", ea);

      // The reader once more over the last reply, with its line-by-line
      // record and its issue list.
      List<String> rsps = messages.getOrDefault("RSP", List.of());
      JsonArray issues = new JsonArray();
      JsonArray parsed = new JsonArray();
      if (!rsps.isEmpty()) {
        TestCase copy = new TestCase();
        copy.setEvalDate(testCase.getEvalDate());
        copy.setPatientDob(testCase.getPatientDob());
        List<TestEvent> copyEvents = new ArrayList<>();
        for (TestEvent te : testCase.getTestEventList()) {
          TestEvent t = new TestEvent();
          t.setEvent(te.getEvent());
          t.setEventDate(te.getEventDate());
          copyEvents.add(t);
        }
        copy.setTestEventList(copyEvents);
        SoftwareResult again = new SoftwareResult();
        List<IISConnector.ParseDebugLine> debug = new ArrayList<>();
        new IISConnector(software, VaccineGroup.getForecastItemList())
            .readRSP(new ArrayList<>(), copy, again, rsps.get(rsps.size() - 1), debug);
        for (ForecastEngineIssue i : again.getIssueList()) {
          JsonObject o = new JsonObject();
          o.addProperty("level", String.valueOf(i.getIssueLevel()));
          o.addProperty("type", String.valueOf(i.getIssueType()));
          o.addProperty("description", i.getDescription());
          o.addProperty("path", i.getPath());
          issues.add(o);
        }
        for (IISConnector.ParseDebugLine d : debug) {
          JsonObject o = new JsonObject();
          o.addProperty("segment", d.getSegmentName());
          o.addProperty("status", String.valueOf(d.getLineStatus()));
          o.addProperty("obsCode", d.getObsCode());
          o.addProperty("reason", d.getLineStatusReason());
          o.addProperty("line", d.getLine());
          parsed.add(o);
        }
      }
      r.add("issues", issues);
      r.add("lines", parsed);
      r.addProperty("rspCount", rsps.size());
    } catch (Exception e) {
      r.addProperty("error", e.toString() + (e.getCause() == null ? "" : " / " + e.getCause()));
      if (!r.has("issues")) {
        r.add("issues", new JsonArray());
      }
    }
    r.addProperty("ms", System.currentTimeMillis() - started);
    return r;
  }

  /** The connector's own Event for [cvx], or a new one when its table lacks it. */
  private static Event eventFor(String cvx) {
    for (Event e : Event.getEventList()) {
      if (cvx.equals(e.getVaccineCvx()) && e.getEventType() == EventType.VACCINATION) {
        return e;
      }
    }
    Event e = new Event();
    e.setEventType(EventType.VACCINATION);
    e.setVaccineCvx(cvx);
    e.setLabel("CVX " + cvx);
    return e;
  }

  private static Date shifted(String isoDate, long days) {
    return toDate(LocalDate.parse(isoDate.substring(0, 10)).plusDays(days));
  }

  private static Date toDate(LocalDate d) {
    return Date.from(d.atStartOfDay(ZoneId.systemDefault()).toInstant());
  }

  private static String ymd(Date d) {
    return d == null ? null : new SimpleDateFormat("yyyy-MM-dd").format(d);
  }
}
